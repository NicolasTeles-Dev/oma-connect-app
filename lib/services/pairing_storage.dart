import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/discovered_computer.dart';

class StoredPairing {
  const StoredPairing({required this.computer, required this.token});
  final DiscoveredComputer computer;
  final String token;
}

class PairingStorage {
  static const _secureTokens = MethodChannel('io.oma-connect/secure-token');
  static const _keys = [
    'paired.computerId',
    'paired.computerName',
    'paired.address',
    'paired.port',
    'paired.tlsFingerprint',
  ];

  Future<StoredPairing?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('paired.computerId');
    final name = prefs.getString('paired.computerName');
    final address = prefs.getString('paired.address');
    final port = prefs.getInt('paired.port');
    final tlsFingerprint = prefs.getString('paired.tlsFingerprint');
    var token = await _secureTokens.invokeMethod<String>('read');
    // Migrate tokens saved by earlier app builds into Android Keystore backed storage.
    final legacyToken = prefs.getString('paired.token');
    if ((token == null || token.isEmpty) && legacyToken != null) {
      await _secureTokens.invokeMethod<void>('write', {'token': legacyToken});
      await prefs.remove('paired.token');
      token = legacyToken;
    }
    if (id == null ||
        name == null ||
        address == null ||
        port == null ||
        tlsFingerprint == null ||
        token == null) {
      if (tlsFingerprint == null && token != null) await clear();
      return null;
    }
    return StoredPairing(
      computer: DiscoveredComputer(
        id: id,
        name: name,
        address: InternetAddress.tryParse(address) ?? InternetAddress(address),
        port: port,
        tlsFingerprint: tlsFingerprint,
      ),
      token: token,
    );
  }

  Future<void> save(DiscoveredComputer computer, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('paired.computerId', computer.id);
    await prefs.setString('paired.computerName', computer.name);
    await prefs.setString('paired.address', computer.address.address);
    await prefs.setInt('paired.port', computer.port);
    if (computer.tlsFingerprint == null) {
      throw StateError(
        'Computer certificate fingerprint is missing. Pair again.',
      );
    }
    await prefs.setString('paired.tlsFingerprint', computer.tlsFingerprint!);
    await _secureTokens.invokeMethod<void>('write', {'token': token});
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _keys) {
      await prefs.remove(key);
    }
    await prefs.remove('paired.token');
    await _secureTokens.invokeMethod<void>('clear');
  }
}
