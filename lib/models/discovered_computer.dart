import 'dart:io';

class DiscoveredComputer {
  const DiscoveredComputer({
    required this.id,
    required this.name,
    required this.address,
    required this.port,
    this.tlsFingerprint,
  });

  final String id;
  final String name;
  final InternetAddress address;
  final int port;
  final String? tlsFingerprint;

  factory DiscoveredComputer.fromAnnouncement(
    Map<String, dynamic> payload,
    InternetAddress address,
  ) {
    final id = payload['id'];
    final name = payload['name'];
    final rawPort = payload['port'];
    final fingerprint = payload['tlsFingerprint'];
    final port = rawPort is num ? rawPort.toInt() : 45455;
    if (id is! String ||
        id.isEmpty ||
        id.length > 128 ||
        name is! String ||
        name.trim().isEmpty ||
        name.length > 128 ||
        port < 1 ||
        port > 65535 ||
        fingerprint is! String ||
        !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(fingerprint)) {
      throw ArgumentError('Invalid computer announcement');
    }
    return DiscoveredComputer(
      id: id,
      name: name.trim(),
      address: address,
      port: port,
      tlsFingerprint: fingerprint.toLowerCase(),
    );
  }
}
