import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/discovered_computer.dart';

class StoredPairing {
  const StoredPairing({required this.computer, required this.token});
  final DiscoveredComputer computer;
  final String token;
}

class PairingStorage {
  static const _keys = [
    'paired.computerId',
    'paired.computerName',
    'paired.address',
    'paired.port',
    'paired.token',
  ];

  Future<StoredPairing?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('paired.computerId');
    final name = prefs.getString('paired.computerName');
    final address = prefs.getString('paired.address');
    final port = prefs.getInt('paired.port');
    final token = prefs.getString('paired.token');
    if (id == null ||
        name == null ||
        address == null ||
        port == null ||
        token == null) {
      return null;
    }
    return StoredPairing(
      computer: DiscoveredComputer(
        id: id,
        name: name,
        address: InternetAddress.tryParse(address) ?? InternetAddress(address),
        port: port,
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
    await prefs.setString('paired.token', token);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in _keys) {
      await prefs.remove(key);
    }
  }
}
