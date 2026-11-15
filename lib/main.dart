import 'dart:async';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'services/discovery_service.dart';

void main() {
  runApp(const OmaConnectApp());
}

class OmaConnectApp extends StatelessWidget {
  const OmaConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Oma Connect',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B8E83),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9AB9AA),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const PairingPage(),
    );
  }
}

class PairingPage extends StatefulWidget {
  const PairingPage({super.key});

  @override
  State<PairingPage> createState() => _PairingPageState();
}

class _PairingPageState extends State<PairingPage> {
  bool _pairingEnabled = false;
  bool _isSearching = false;
  String? _searchError;
  List<DiscoveredComputer> _computers = const [];
  DiscoveredComputer? _pairingTarget;
  String? _pairingCode;
  bool _pairingConfirmed = false;
  bool _isConfirming = false;
  Timer? _heartbeatTimer;
  final Battery _battery = Battery();
  final DiscoveryService _discoveryService = DiscoveryService();

  Future<void> _searchForComputers() async {
    if (_isSearching) return;

    setState(() {
      _isSearching = true;
      _searchError = null;
      _computers = const [];
    });

    try {
      final computers = await _discoveryService.discover();
      if (!mounted) return;
      setState(() => _computers = computers);
    } on SocketException catch (error) {
      if (!mounted) return;
      setState(() => _searchError = error.message);
    } finally {
      if (!mounted) return;
      setState(() => _isSearching = false);
    }
  }

  Future<void> _requestPairing(DiscoveredComputer computer) async {
    setState(() {
      _pairingTarget = computer;
      _pairingCode = null;
      _pairingConfirmed = false;
      _searchError = null;
    });

    try {
      final challenge = await _discoveryService.requestPairing(computer);
      if (!mounted) return;
      setState(() => _pairingCode = challenge.code);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _searchError = 'Pairing failed: $error');
    }
  }

  Future<void> _confirmPairing() async {
    final computer = _pairingTarget;
    final code = _pairingCode;
    if (computer == null || code == null || _isConfirming) return;

    setState(() => _isConfirming = true);
    try {
      await _discoveryService.confirmPairing(computer, code);
      if (!mounted) return;
      setState(() => _pairingConfirmed = true);
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => _sendHeartbeat(),
      );
      await _sendHeartbeat();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _searchError = 'Confirmation failed: $error');
    } finally {
      if (!mounted) return;
      setState(() => _isConfirming = false);
    }
  }

  Future<void> _sendHeartbeat() async {
    final computer = _pairingTarget;
    if (computer == null || !_pairingConfirmed) return;
    try {
      final battery = await _battery.batteryLevel;
      final batteryState = await _battery.batteryState;
      await _discoveryService.sendHeartbeat(
        computer,
        battery: battery,
        charging: batteryState == BatteryState.charging ||
            batteryState == BatteryState.full,
      );
    } on Object {
      // The next heartbeat can recover from a temporary network interruption.
    }
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Oma Connect'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              children: [
                Icon(
                  Icons.devices_other_outlined,
                  size: 72,
                  color: colors.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  'No device connected',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Pair this phone with an Omarchy computer to share information and actions.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 32),
                Card(
                  child: SwitchListTile.adaptive(
                    value: _pairingEnabled,
                    onChanged: (enabled) {
                      setState(() => _pairingEnabled = enabled);
                    },
                    title: const Text('Pairing mode'),
                    subtitle: Text(
                      _pairingEnabled
                          ? 'This phone is discoverable'
                          : 'Enable to make this phone discoverable',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _pairingEnabled ? _searchForComputers : null,
                  icon: _isSearching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(
                    _isSearching ? 'Searching…' : 'Search for computers',
                  ),
                ),
                if (_searchError != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Discovery failed: $_searchError',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.error),
                  ),
                ],
                if (!_isSearching && _searchError == null && _computers.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Computers found',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final computer in _computers)
                    Card(
                      child: ListTile(
                        onTap: () => _requestPairing(computer),
                        leading: const Icon(Icons.computer_outlined),
                        title: Text(computer.name),
                        subtitle: Text(computer.address.address),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    ),
                ],
                if (_pairingTarget != null && _pairingCode != null) ...[
                  const SizedBox(height: 24),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.key_outlined),
                      title: Text('Pair with ${_pairingTarget!.name}'),
                      subtitle: Text(
                        _pairingConfirmed
                            ? 'Pairing confirmed'
                            : 'Confirmation code: ${_pairingCode!}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  if (!_pairingConfirmed)
                    FilledButton.icon(
                      onPressed: _isConfirming ? null : _confirmPairing,
                      icon: _isConfirming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check),
                      label: Text(
                        _isConfirming ? 'Confirming…' : 'Confirm pairing',
                      ),
                    ),
                ],
                if (!_isSearching && _searchError == null && _computers.isEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'No computers found on this network yet.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  _pairingCode != null
                      ? 'Enter this code on the computer to confirm pairing.'
                      : _computers.isNotEmpty
                          ? 'Select a computer to start pairing.'
                          : 'No computer has answered yet. Make sure the Oma Connect service is running.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
