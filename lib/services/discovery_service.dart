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
}
