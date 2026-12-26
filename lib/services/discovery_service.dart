import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/discovered_computer.dart';

class DiscoveryService {
  static const discoveryPort = 45454;
  static const announcementType = 'oma.announce';

  Future<List<DiscoveredComputer>> discover({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      0,
      reuseAddress: true,
    );
    final computers = <String, DiscoveredComputer>{};
    final completer = Completer<List<DiscoveredComputer>>();
    Timer? timer;

    void finish() {
      if (completer.isCompleted) return;
      timer?.cancel();
      socket.close();
      completer.complete(computers.values.toList());
    }

    socket.broadcastEnabled = true;
    socket.listen((event) {
      if (event != RawSocketEvent.read) return;

      Datagram? datagram;
      while ((datagram = socket.receive()) != null) {
        final packet = datagram;
        if (packet == null) break;
        try {
          final message = jsonDecode(utf8.decode(packet.data));
          if (message is! Map<String, dynamic> ||
              message['type'] != announcementType) {
            continue;
          }

          final computer = DiscoveredComputer.fromAnnouncement(
            message,
            packet.address,
          );
          computers[computer.id] = computer;
        } on FormatException {
          // Ignore unrelated UDP traffic on the discovery port.
        }
      }
    });

    final request = utf8.encode(
      jsonEncode(<String, Object>{'type': 'oma.discover', 'version': 1}),
    );
    // Send to the global broadcast and to each interface's directed broadcast.
    // Some Wi-Fi networks discard 255.255.255.255 but allow (for example)
    // 192.168.1.255. Loopback keeps Linux-to-Linux development working.
    final destinations = <InternetAddress>{
      InternetAddress('255.255.255.255'),
      InternetAddress.loopbackIPv4,
    };
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
      includeLinkLocal: true,
    );
    for (final networkInterface in interfaces) {
      for (final address in networkInterface.addresses) {
        final broadcast = address.broadcast;
        if (broadcast != null) destinations.add(broadcast);
      }
    }

    for (final destination in destinations) {
      socket.send(request, destination, discoveryPort);
    }

    timer = Timer(timeout, finish);
    return completer.future;
  }

  /// Requests pairing with the short-lived code shown on the computer.
  Future<String> pair(
    DiscoveredComputer computer, {
    required String code,
  }) async {
    final socket = await Socket.connect(computer.address, computer.port);
    final completer = Completer<String>();
    var buffer = '';

    socket.listen(
      (data) {
        buffer += utf8.decode(data);
        final messages = buffer.split('\n');
        buffer = messages.removeLast();

        for (final rawMessage in messages) {
          if (rawMessage.trim().isEmpty) continue;
          final message = jsonDecode(rawMessage) as Map<String, dynamic>;
          if (message['type'] == 'oma.pair.accepted') {
            final token = message['token'] as String?;
            if (token == null || token.isEmpty) {
              completer.completeError(
                StateError('Computer returned an invalid pairing token.'),
              );
            } else {
              completer.complete(token);
            }
            socket.destroy();
            return;
          }
          if (message['type'] == 'oma.pair.rejected') {
            completer.completeError(
              StateError(
                _pairingError(
                  message['reason'] as String? ?? 'pairing_rejected',
                ),
              ),
            );
            socket.destroy();
            return;
          }
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!completer.isCompleted) completer.completeError(error, stackTrace);
      },
    );

    socket.write(
      '${jsonEncode({
        'type': 'oma.pair.request',
        'version': 1,
        'code': code,
        'device': {'name': 'Oma Connect mobile app'},
      })}\n',
    );

    try {
      return await completer.future.timeout(const Duration(seconds: 10));
    } on TimeoutException {
      socket.destroy();
      rethrow;
    }
  }

  String _pairingError(String reason) => switch (reason) {
    'invalid_pairing_code' => 'The code is incorrect or has expired.',
    'too_many_attempts' =>
      'Too many attempts. Turn pairing mode off and on to get a new code.',
    'pairing_unavailable' => 'Pairing mode is off on the computer.',
    _ => 'Pairing was rejected by the computer.',
  };

  String _actionError(String reason) => switch (reason) {
    'no_media_player' => 'No media player is active on the computer.',
    'media_unavailable' => 'The computer media service is unavailable.',
    'action_unavailable' => 'This action is not available on the computer.',
    'action_failed' => 'The computer could not complete this action.',
    'unauthorized' => 'The saved pairing is no longer authorized.',
    _ => 'The computer could not complete this action.',
  };

  Future<void> sendHeartbeat(
    DiscoveredComputer computer, {
    required String token,
    required int battery,
    required bool charging,
  }) async {
    final socket = await Socket.connect(computer.address, computer.port);
    socket.write(
      '${jsonEncode({
        'type': 'oma.heartbeat',
        'version': 1,
        'token': token,
        'device': {'name': 'Oma Connect mobile app', 'platform': Platform.operatingSystem, 'battery': battery, 'charging': charging},
      })}\n',
    );
    await socket.flush();
    await socket.close();
  }

  Future<void> requestAction(
    DiscoveredComputer computer, {
    required String token,
    required String action,
  }) async {
    final socket = await Socket.connect(computer.address, computer.port);
    final completer = Completer<void>();
    var buffer = '';
    final requestId = DateTime.now().microsecondsSinceEpoch.toString();

    socket.listen(
      (data) {
        buffer += utf8.decode(data);
        final messages = buffer.split('\n');
        buffer = messages.removeLast();
        for (final rawMessage in messages) {
          if (rawMessage.trim().isEmpty) continue;
          final message = jsonDecode(rawMessage) as Map<String, dynamic>;
          if (message['type'] != 'oma.action.response' ||
              message['requestId'] != requestId) {
            continue;
          }
          if (message['ok'] == true) {
            completer.complete();
          } else {
            completer.completeError(
              StateError(
                _actionError(message['error'] as String? ?? 'action_failed'),
              ),
            );
          }
          socket.destroy();
          return;
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!completer.isCompleted) completer.completeError(error, stackTrace);
      },
    );

    socket.write(
      '${jsonEncode({'type': 'oma.action.request', 'version': 1, 'requestId': requestId, 'token': token, 'action': action})}\n',
    );

    return completer.future.timeout(const Duration(seconds: 5));
  }
}
