import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DiscoveredComputer {
  const DiscoveredComputer({
    required this.id,
    required this.name,
    required this.address,
    required this.port,
  });

  final String id;
  final String name;
  final InternetAddress address;
  final int port;

  factory DiscoveredComputer.fromAnnouncement(
    Map<String, dynamic> payload,
    InternetAddress address,
  ) {
    return DiscoveredComputer(
      id: payload['id'] as String? ?? address.address,
      name: payload['name'] as String? ?? 'Oma Connect computer',
      address: address,
      port: (payload['port'] as num?)?.toInt() ?? 45455,
    );
  }
}

class PairingChallenge {
  const PairingChallenge({
    required this.computerName,
    required this.code,
  });

  final String computerName;
  final String code;
}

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
        try {
          final message = jsonDecode(utf8.decode(datagram!.data));
          if (message is! Map<String, dynamic> ||
              message['type'] != announcementType) {
            continue;
          }

          final computer = DiscoveredComputer.fromAnnouncement(
            message,
            datagram!.address,
          );
          computers[computer.id] = computer;
        } on FormatException {
          // Ignore unrelated UDP traffic on the discovery port.
        }
      }
    });

    final request = utf8.encode(jsonEncode(<String, Object>{
      'type': 'oma.discover',
      'version': 1,
    }));
    // Broadcast is used by phones on the local network. The loopback request
    // makes Linux-to-Linux development work even when the network interface
    // or firewall does not route a broadcast back to the same machine.
    for (final destination in <InternetAddress>[
      InternetAddress('255.255.255.255'),
      InternetAddress.loopbackIPv4,
    ]) {
      socket.send(request, destination, discoveryPort);
    }

    timer = Timer(timeout, finish);
    return completer.future;
  }

  Future<PairingChallenge> requestPairing(DiscoveredComputer computer) async {
    final socket = await Socket.connect(computer.address, computer.port);
    final completer = Completer<PairingChallenge>();
    var buffer = '';

    socket.listen(
      (data) {
        buffer += utf8.decode(data);
        final messages = buffer.split('\n');
        buffer = messages.removeLast();

        for (final rawMessage in messages) {
          if (rawMessage.trim().isEmpty) continue;
          final message = jsonDecode(rawMessage) as Map<String, dynamic>;
          if (message['type'] == 'oma.pair.challenge') {
            completer.complete(
              PairingChallenge(
                computerName: message['computerName'] as String? ?? computer.name,
                code: message['code'] as String? ?? '',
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

    socket.write('${jsonEncode({
      'type': 'oma.pair.request',
      'version': 1,
      'device': {'name': 'Oma Connect mobile app'},
    })}\n');

    return completer.future.timeout(const Duration(seconds: 5));
  }

  Future<void> confirmPairing(
    DiscoveredComputer computer,
    String code,
  ) async {
    final socket = await Socket.connect(computer.address, computer.port);
    final completer = Completer<void>();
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
            completer.complete();
            socket.destroy();
            return;
          }
          if (message['type'] == 'oma.pair.rejected') {
            completer.completeError(
              StateError(message['reason'] as String? ?? 'Pairing rejected'),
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

    socket.write('${jsonEncode({
      'type': 'oma.pair.confirm',
      'version': 1,
      'code': code,
    })}\n');

    return completer.future.timeout(const Duration(seconds: 5));
  }
}
