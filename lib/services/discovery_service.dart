import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;

import '../models/discovered_computer.dart';

class DiscoveryService {
  static const discoveryPort = 45454;
  static const protocolVersion = 2;
  static const announcementType = 'oma.announce';
  static const _connectTimeout = Duration(seconds: 3);
  static const _responseTimeout = Duration(seconds: 6);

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
    Timer? retryTimer;

    void finish() {
      if (completer.isCompleted) return;
      timer?.cancel();
      retryTimer?.cancel();
      socket.close();
      completer.complete(computers.values.toList());
    }

    void fail(Object error, [StackTrace? stackTrace]) {
      if (completer.isCompleted) return;
      timer?.cancel();
      retryTimer?.cancel();
      socket.close();
      completer.completeError(error, stackTrace);
    }

    socket.broadcastEnabled = true;
    socket.listen(
      (event) {
        if (event != RawSocketEvent.read) return;
        Datagram? datagram;
        while ((datagram = socket.receive()) != null) {
          final packet = datagram;
          if (packet == null) break;
          try {
            final message = jsonDecode(utf8.decode(packet.data));
            if (message is! Map<String, dynamic> ||
                message['type'] != announcementType ||
                message['version'] != protocolVersion) {
              continue;
            }
            final computer = DiscoveredComputer.fromAnnouncement(
              message,
              packet.address,
            );
            computers[computer.id] = computer;
          } on FormatException {
            // Ignore unrelated or malformed UDP packets.
          } on ArgumentError {
            // Ignore announcements with an invalid address or port.
          }
        }
      },
      onError: (Object error, StackTrace stackTrace) => fail(error, stackTrace),
    );

    try {
      final request = utf8.encode(
        jsonEncode({'type': 'oma.discover', 'version': protocolVersion}),
      );
      final destinations = <InternetAddress>{
        InternetAddress('255.255.255.255'),
        InternetAddress.loopbackIPv4,
      };
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: true,
      );
      if (!completer.isCompleted) {
        for (final networkInterface in interfaces) {
          for (final address in networkInterface.addresses) {
            final broadcast = address.broadcast;
            if (broadcast != null) destinations.add(broadcast);
          }
        }

        void sendDiscovery() {
          for (final destination in destinations) {
            socket.send(request, destination, discoveryPort);
          }
        }

        sendDiscovery();
        var retries = 0;
        retryTimer = Timer.periodic(const Duration(milliseconds: 400), (retry) {
          if (++retries >= 3) {
            retry.cancel();
            return;
          }
          sendDiscovery();
        });
        timer = Timer(timeout, finish);
      }
    } on Object catch (error, stackTrace) {
      fail(error, stackTrace);
    }
    return completer.future;
  }

  Future<String> pair(
    DiscoveredComputer computer, {
    required String code,
  }) async {
    final message = await _exchange(computer, {
      'type': 'oma.pair.request',
      'version': protocolVersion,
      'code': code,
      'device': {'name': 'Oma Connect', 'platform': 'Android'},
    });
    if (message['type'] == 'oma.pair.rejected') {
      if (message['version'] != protocolVersion) {
        throw const FormatException(
          'The computer uses an incompatible protocol version.',
        );
      }
      throw StateError(
        _pairingError(message['reason'] as String? ?? 'pairing_rejected'),
      );
    }
    if (message['type'] != 'oma.pair.accepted' ||
        message['version'] != protocolVersion) {
      throw const FormatException(
        'The computer returned an unexpected pairing response.',
      );
    }
    final token = message['token'];
    if (token is! String || token.length < 32) {
      throw const FormatException(
        'The computer returned an invalid pairing token.',
      );
    }
    return token;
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
    'unauthorized' => 'Pairing was revoked on the computer. Pair again.',
    'rate_limited' => 'Too many actions in a short time. Wait and try again.',
    'invalid_message' =>
      'The computer rejected the request. Update both components.',
    'clipboard_unavailable' => 'The desktop clipboard is unavailable.',
    'clipboard_too_large' => 'Clipboard text exceeds the 8 KB limit.',
    _ => 'The computer could not complete this action.',
  };

  Future<void> sendHeartbeat(
    DiscoveredComputer computer, {
    required String token,
    required int battery,
    required bool charging,
  }) async {
    final message = await _exchange(computer, {
      'type': 'oma.heartbeat',
      'version': protocolVersion,
      'token': token,
      'device': {
        'name': 'Oma Connect',
        'platform': 'Android',
        'battery': battery,
        'charging': charging,
      },
    });
    if (message['type'] != 'oma.heartbeat.response' ||
        message['version'] != protocolVersion ||
        message['ok'] != true) {
      throw StateError(
        _actionError(message['error'] as String? ?? 'action_failed'),
      );
    }
  }

  Future<Map<String, dynamic>> requestAction(
    DiscoveredComputer computer, {
    required String token,
    required String action,
    String? mediaPlayer,
    int? volumePercent,
    String? text,
  }) async {
    final requestId = DateTime.now().microsecondsSinceEpoch.toString();
    final request = <String, Object?>{
      'type': 'oma.action.request',
      'version': protocolVersion,
      'requestId': requestId,
      'token': token,
      'action': action,
    };
    if (mediaPlayer != null) request['player'] = mediaPlayer;
    if (volumePercent != null) request['volumePercent'] = volumePercent;
    if (text != null) request['text'] = text;
    final message = await _exchange(computer, request);
    if (message['type'] != 'oma.action.response' ||
        message['version'] != protocolVersion ||
        message['requestId'] != requestId) {
      throw const FormatException(
        'The computer returned an unexpected action response.',
      );
    }
    if (message['ok'] != true) {
      throw StateError(
        _actionError(message['error'] as String? ?? 'action_failed'),
      );
    }
    final data = message['data'];
    return data is Map<String, dynamic> ? data : const <String, dynamic>{};
  }

  Future<void> revokePairing(
    DiscoveredComputer computer, {
    required String token,
  }) async {
    final message = await _exchange(computer, {
      'type': 'oma.pair.revoke',
      'version': protocolVersion,
      'token': token,
    });
    if (message['type'] != 'oma.pair.revoke.response' ||
        message['version'] != protocolVersion ||
        message['ok'] != true) {
      throw StateError(
        _actionError(message['error'] as String? ?? 'action_failed'),
      );
    }
  }

  Future<Map<String, dynamic>> _exchange(
    DiscoveredComputer computer,
    Map<String, Object?> request,
  ) async {
    final fingerprint = computer.tlsFingerprint;
    if (fingerprint == null || fingerprint.length != 64) {
      throw StateError(
        'This computer needs to be paired again to verify its identity.',
      );
    }
    final socket = await SecureSocket.connect(
      computer.address,
      computer.port,
      timeout: _connectTimeout,
      context: SecurityContext(withTrustedRoots: false),
      onBadCertificate: (certificate) =>
          crypto.sha256.convert(certificate.der).toString() == fingerprint,
    );
    try {
      socket.write('${jsonEncode(request)}\n');
      await socket.flush();
      final line = await utf8.decoder
          .bind(socket)
          .transform(const LineSplitter())
          .first
          .timeout(_responseTimeout);
      if (line.length > 65_536) {
        throw const FormatException('Response is too large.');
      }
      final decoded = jsonDecode(line);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'The computer returned an invalid response.',
        );
      }
      return decoded;
    } finally {
      socket.destroy();
    }
  }
}
