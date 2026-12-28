import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:oma_connect/models/discovered_computer.dart';

void main() {
  test('parses a TLS pinned desktop announcement', () {
    final fingerprint = List.generate(
      32,
      (index) => index.toRadixString(16).padLeft(2, '0'),
    ).join(':').toUpperCase();
    final computer = DiscoveredComputer.fromAnnouncement({
      'id': 'desktop-1',
      'name': 'Omarchy workstation',
      'port': 45455,
      'tlsFingerprint': fingerprint,
    }, InternetAddress('192.168.1.42'));

    expect(computer.id, 'desktop-1');
    expect(computer.port, 45455);
    expect(
      computer.tlsFingerprint,
      List.generate(
        32,
        (index) => index.toRadixString(16).padLeft(2, '0'),
      ).join(),
    );
  });

  test('rejects announcements without an identity fingerprint', () {
    expect(
      () => DiscoveredComputer.fromAnnouncement({
        'id': 'desktop-1',
        'name': 'Omarchy workstation',
        'port': 45455,
      }, InternetAddress('192.168.1.42')),
      throwsArgumentError,
    );
  });
}
