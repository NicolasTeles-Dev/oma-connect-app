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
  ) => DiscoveredComputer(
    id: payload['id'] as String? ?? address.address,
    name: payload['name'] as String? ?? 'Oma Connect computer',
    address: address,
    port: (payload['port'] as num?)?.toInt() ?? 45455,
  );
}
