import 'dart:async';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/discovered_computer.dart';
import '../services/discovery_service.dart';
import '../services/pairing_storage.dart';
import 'connected_computer_page.dart';

class PairingPage extends StatefulWidget {
  const PairingPage({super.key});

  @override
  State<PairingPage> createState() => _PairingPageState();
}

class _PairingPageState extends State<PairingPage> {
  final TextEditingController _pairingCodeController = TextEditingController();
  bool _pairingEnabled = false;
  bool _isSearching = false;
  bool _isPairing = false;
  String? _searchError;
  String? _pairingError;
  List<DiscoveredComputer> _computers = const [];
  DiscoveredComputer? _pairingTarget;
  bool _pairingConfirmed = false;
  bool _isLockingComputer = false;
  String? _authToken;
  bool _reconnectInProgress = false;
  Timer? _heartbeatTimer;
  final Battery _battery = Battery();
  final DiscoveryService _discoveryService = DiscoveryService();
  final PairingStorage _pairingStorage = PairingStorage();

  @override
  void initState() {
    super.initState();
    _restorePairing();
  }

  Future<void> _restorePairing() async {
    try {
      final stored = await _pairingStorage.load();
      if (stored == null || !mounted) return;
      setState(() {
        _pairingTarget = stored.computer;
        _authToken = stored.token;
        _pairingConfirmed = true;
      });
      _startHeartbeat();
      await _sendHeartbeat();
    } on Object {
      // Storage can be unavailable in a desktop preview or widget test.
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _sendHeartbeat(),
    );
  }

  Future<void> _savePairing(DiscoveredComputer computer, String token) async {
    await _pairingStorage.save(computer, token);
  }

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
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _selectComputer(DiscoveredComputer computer) {
    setState(() {
      _pairingTarget = computer;
      _pairingConfirmed = false;
      _pairingError = null;
      _pairingCodeController.clear();
    });
  }

  Future<void> _submitPairingCode() async {
    final computer = _pairingTarget;
    final code = _pairingCodeController.text.trim();
    if (computer == null || _isPairing) return;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() {
        _pairingError = 'Enter the six-digit code shown on the computer.';
      });
      return;
    }

    setState(() {
      _isPairing = true;
      _pairingError = null;
    });

    try {
      _authToken = await _discoveryService.pair(computer, code: code);
      await _savePairing(computer, _authToken!);
      if (!mounted) return;
      setState(() {
        _pairingConfirmed = true;
        _isPairing = false;
      });
      _startHeartbeat();
      await _sendHeartbeat();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _isPairing = false;
        _authToken = null;
        final detail = error is StateError ? error.message : error;
        _pairingError = 'Could not connect: $detail';
      });
    } finally {
      if (mounted && !_pairingConfirmed && _isPairing) {
        setState(() => _isPairing = false);
      }
    }
  }

  Future<void> _sendHeartbeat() async {
    final computer = _pairingTarget;
    final token = _authToken;
    if (computer == null || token == null || !_pairingConfirmed) return;
    try {
      final battery = await _battery.batteryLevel;
      final batteryState = await _battery.batteryState;
      await _discoveryService.sendHeartbeat(
        computer,
        token: token,
        battery: battery,
        charging:
            batteryState == BatteryState.charging ||
            batteryState == BatteryState.full,
      );
    } on Object {
      // A DHCP change can invalidate the saved address. Rediscover the same
      // computer and retry with its current address.
      await _rediscoverPairedComputer();
    }
  }

  Future<void> _rediscoverPairedComputer() async {
    if (_reconnectInProgress || _pairingTarget == null) return;
    _reconnectInProgress = true;
    try {
      final computers = await _discoveryService.discover(
        timeout: const Duration(seconds: 1),
      );
      final current = _pairingTarget;
      DiscoveredComputer? match;
      for (final computer in computers) {
        if (computer.id == current?.id) {
          match = computer;
          break;
        }
      }
      if (match == null || !mounted) return;
      setState(() => _pairingTarget = match);
      if (_authToken != null) await _savePairing(match, _authToken!);
      await _sendHeartbeat();
    } on Object {
      // The next scheduled heartbeat will retry discovery.
    } finally {
      _reconnectInProgress = false;
    }
  }

  Future<void> _forgetPairing() async {
    _heartbeatTimer?.cancel();
    await _pairingStorage.clear();
    if (!mounted) return;
    setState(() {
      _pairingTarget = null;
      _authToken = null;
      _pairingConfirmed = false;
      _pairingEnabled = false;
      _computers = const [];
    });
  }

  Future<void> _lockComputer() async {
    final computer = _pairingTarget;
    final token = _authToken;
    if (computer == null || token == null || _isLockingComputer) return;
    setState(() => _isLockingComputer = true);
    try {
      await _discoveryService.requestAction(
        computer,
        token: token,
        action: 'lock.screen',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Computer locked')));
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not lock computer: $error')),
      );
    } finally {
      if (mounted) setState(() => _isLockingComputer = false);
    }
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _pairingCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectedComputer = _pairingTarget;
    if (_pairingConfirmed && connectedComputer != null) {
      return ConnectedComputerPage(
        computer: connectedComputer,
        isLocking: _isLockingComputer,
        onRefresh: _sendHeartbeat,
        onLock: _lockComputer,
        onForget: _forgetPairing,
      );
    }

    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Oma Connect'), centerTitle: false),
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
                const SizedBox(height: 16),
                Text(
                  'No device connected',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Pair this phone with an Omarchy computer to share information and actions.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: colors.onSurfaceVariant),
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
                          ? 'Ready to search for computers on this network'
                          : 'Enable to search for computers on this network',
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
                    'Error: $_searchError',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.error),
                  ),
                ],
                if (!_isSearching &&
                    _searchError == null &&
                    _computers.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Computers found',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final computer in _computers)
                    Card(
                      child: ListTile(
                        onTap: () => _selectComputer(computer),
                        leading: const Icon(Icons.computer_outlined),
                        title: Text(computer.name),
                        subtitle: Text(computer.address.address),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    ),
                ],
                if (_pairingTarget != null) ...[
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Connect to ${_pairingTarget!.name}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Enter the six-digit code shown in the Oma Connect panel on your computer.',
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _pairingCodeController,
                            enabled: !_isPairing,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            maxLength: 6,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onSubmitted: (_) => _submitPairingCode(),
                            decoration: const InputDecoration(
                              labelText: 'Pairing code',
                              hintText: '123456',
                              prefixIcon: Icon(Icons.password_outlined),
                              counterText: '',
                            ),
                          ),
                          if (_pairingError != null) ...[
                            const SizedBox(height: 8),
                            Text(_pairingError!, style: TextStyle(color: colors.error)),
                          ],
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _isPairing ? null : _submitPairingCode,
                            icon: _isPairing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.link),
                            label: Text(_isPairing ? 'Connecting…' : 'Connect'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (!_isSearching &&
                    _searchError == null &&
                    _computers.isEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'No computers found on this network yet.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  _computers.isNotEmpty
                      ? 'Select a computer, then enter the code shown in its panel.'
                      : 'No computer has answered yet. Make sure the Oma Connect service is running.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
