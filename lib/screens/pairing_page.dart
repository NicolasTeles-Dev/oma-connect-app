import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/discovered_computer.dart';
import '../services/discovery_service.dart';
import '../services/pairing_storage.dart';
import '../widgets/omarchy_surface_background.dart';
import 'connected_computer_page.dart';
import 'settings_page.dart';

String _formatFingerprint(String? fingerprint) {
  if (fingerprint == null || fingerprint.length != 64) return 'Unavailable';
  return RegExp(r'.{4}')
      .allMatches(fingerprint)
      .map((match) => match.group(0))
      .join(' ');
}

class PairingPage extends StatefulWidget {
  const PairingPage({super.key});

  @override
  State<PairingPage> createState() => _PairingPageState();
}

class _PairingPageState extends State<PairingPage> with WidgetsBindingObserver {
  final TextEditingController _pairingCodeController = TextEditingController();
  bool _pairingEnabled = false;
  bool _isSearching = false;
  bool _isPairing = false;
  bool _hasSearched = false;
  String? _searchError;
  String? _pairingError;
  List<DiscoveredComputer> _computers = const [];
  DiscoveredComputer? _pairingTarget;
  bool _pairingConfirmed = false;
  bool _fingerprintConfirmed = false;
  String? _busyAction;
  String? _authToken;
  bool _reconnectInProgress = false;
  bool _heartbeatInProgress = false;
  String _connectionState = 'checking';
  String? _connectionMessage;
  DateTime? _lastHeartbeatAt;
  Map<String, dynamic> _desktopStatus = const {};
  String? _selectedMediaPlayer;
  Timer? _heartbeatTimer;
  final Battery _battery = Battery();
  final DiscoveryService _discoveryService = DiscoveryService();
  final PairingStorage _pairingStorage = PairingStorage();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restorePairing();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pairingConfirmed) {
      _startHeartbeat();
      _sendHeartbeat();
      _refreshDesktopStatus();
    } else if (state == AppLifecycleState.paused) {
      _heartbeatTimer?.cancel();
    }
  }

  Future<void> _restorePairing() async {
    try {
      final stored = await _pairingStorage.load();
      if (stored == null || !mounted) return;
      setState(() {
        _pairingTarget = stored.computer;
        _authToken = stored.token;
        _pairingConfirmed = true;
        _connectionState = 'checking';
      });
      _startHeartbeat();
      await _rediscoverPairedComputer();
      await _sendHeartbeat();
      await _refreshDesktopStatus();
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
      _hasSearched = true;
      _searchError = null;
      _computers = const [];
    });

    try {
      final computers = await _discoveryService.discover();
      if (!mounted) return;
      setState(() => _computers = computers);
    } on SocketException catch (error) {
      if (!mounted) return;
      setState(
        () => _searchError =
            '${error.message} Check local-network access and Wi-Fi.',
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _searchError = error.toString());
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _selectComputer(DiscoveredComputer computer) {
    setState(() {
      _pairingTarget = computer;
      _pairingConfirmed = false;
      _pairingError = null;
      _fingerprintConfirmed = false;
      _pairingCodeController.clear();
    });
  }

  Future<void> _submitPairingCode() async {
    final computer = _pairingTarget;
    final code = _pairingCodeController.text.trim();
    if (computer == null || _isPairing) return;
    if (!_fingerprintConfirmed) {
      setState(
        () => _pairingError = 'Compare the certificate fingerprint with the one shown on your computer.',
      );
      return;
    }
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
      final token = await _discoveryService.pair(computer, code: code);
      try {
        await _savePairing(computer, token);
      } on Object {
        try {
          await _discoveryService.revokePairing(computer, token: token);
        } on Object {
          // The next pairing attempt will replace the desktop token.
        }
        rethrow;
      }
      _authToken = token;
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

  Future<void> _sendHeartbeat({bool allowRetry = true}) async {
    if (_heartbeatInProgress) return;
    final computer = _pairingTarget;
    final token = _authToken;
    if (computer == null || token == null || !_pairingConfirmed) return;
    _heartbeatInProgress = true;
    var retryAfterDiscovery = false;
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
      if (mounted) {
        setState(() {
          _connectionState = 'connected';
          _connectionMessage = null;
          _lastHeartbeatAt = DateTime.now();
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _connectionState = 'offline';
          _connectionMessage = _friendlyError(error);
        });
      }
      // A DHCP change can invalidate the saved address. Rediscover the same
      // computer and retry with its current address.
      if (allowRetry &&
          (error is! StateError ||
              !error.message.toString().contains('revoked'))) {
        retryAfterDiscovery = await _rediscoverPairedComputer();
      }
    } finally {
      _heartbeatInProgress = false;
    }
    if (retryAfterDiscovery) await _sendHeartbeat(allowRetry: false);
  }

  Future<bool> _rediscoverPairedComputer() async {
    if (_reconnectInProgress || _pairingTarget == null) return false;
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
      if (match == null || !mounted) return false;
      if (current?.tlsFingerprint != match.tlsFingerprint) {
        setState(() {
          _connectionState = 'offline';
          _connectionMessage = 'Computer identity changed. Remove this pairing and compare the new fingerprint before pairing again.';
        });
        return false;
      }
      setState(() => _pairingTarget = match);
      if (_authToken != null) await _savePairing(match, _authToken!);
      return true;
    } on Object {
      // The next scheduled heartbeat will retry discovery.
      return false;
    } finally {
      _reconnectInProgress = false;
    }
  }

  Future<void> _forgetPairing() async {
    _heartbeatTimer?.cancel();
    final computer = _pairingTarget;
    final token = _authToken;
    Object? revokeError;
    var revokeSkipped = false;
    if (computer != null && token != null && _connectionState == 'connected') {
      try {
        await _discoveryService.revokePairing(computer, token: token);
      } on Object catch (error) {
        revokeError = error;
      }
    } else if (computer != null && token != null) {
      revokeSkipped = true;
    }
    await _pairingStorage.clear();
    if (!mounted) return;
    setState(() {
      _pairingTarget = null;
      _authToken = null;
      _pairingConfirmed = false;
      _pairingEnabled = false;
      _computers = const [];
      _connectionState = 'checking';
      _connectionMessage = null;
      _desktopStatus = const {};
    });
    if (revokeError != null || revokeSkipped) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            revokeError == null
                ? 'Removed from this phone. The computer is offline, so its saved pairing must be removed there too.'
                : 'Removed from this phone. The computer could not confirm revocation: ${_friendlyError(revokeError)}',
          ),
        ),
      );
    }
  }

  Future<void> _refreshDesktopStatus() async {
    final computer = _pairingTarget;
    final token = _authToken;
    if (computer == null || token == null) return;
    try {
      final status = await _discoveryService.requestAction(
        computer,
        token: token,
        action: 'system.status',
      );
      if (!mounted) return;
      final players = status['mediaPlayers'];
      final availablePlayers = players is List
          ? players.whereType<String>().toList()
          : const <String>[];
      setState(() {
        _desktopStatus = status;
        if (!availablePlayers.contains(_selectedMediaPlayer)) {
          _selectedMediaPlayer = availablePlayers.isEmpty
              ? null
              : availablePlayers.first;
        }
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _connectionState = 'offline';
        _connectionMessage = _friendlyError(error);
      });
    }
  }

  Future<void> _sendAction(String action, {int? volumePercent}) async {
    final computer = _pairingTarget;
    final token = _authToken;
    if (computer == null || token == null || _busyAction != null) return;
    setState(() => _busyAction = action);
    try {
      await _discoveryService.requestAction(
        computer,
        token: token,
        action: action,
        mediaPlayer: _selectedMediaPlayer,
        volumePercent: volumePercent,
      );
      await _refreshDesktopStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_actionLabels[action] ?? 'Action'} completed'),
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      if (error is StateError && error.message.toString().contains('revoked')) {
        setState(() {
          _connectionState = 'offline';
          _connectionMessage = 'Pairing was revoked on the computer. Remove this saved computer and pair again.';
        });
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not run action: ${_friendlyError(error)}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _sendPhoneClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The phone clipboard is empty.')),
        );
      }
      return;
    }
    if (utf8.encode(text).length > 8192) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clipboard text is larger than 8 KB.')),
        );
      }
      return;
    }
    await _runClipboardAction('clipboard.write', text: text);
  }

  Future<void> _receiveDesktopClipboard() async {
    final result = await _runClipboardAction('clipboard.read');
    final text = result?['text'];
    if (text is String) await Clipboard.setData(ClipboardData(text: text));
  }

  Future<Map<String, dynamic>?> _runClipboardAction(
    String action, {
    String? text,
  }) async {
    final computer = _pairingTarget;
    final token = _authToken;
    if (computer == null || token == null || _busyAction != null) return null;
    setState(() => _busyAction = action);
    try {
      final result = await _discoveryService.requestAction(
        computer,
        token: token,
        action: action,
        text: text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == 'clipboard.write'
                  ? 'Phone clipboard sent to desktop.'
                  : 'Desktop clipboard copied to phone.',
            ),
          ),
        );
      }
      return result;
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Clipboard transfer failed: ${_friendlyError(error)}',
            ),
          ),
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  String _friendlyError(Object error) => error is StateError
      ? error.message.toString()
      : error is SocketException
      ? 'Computer not reachable. Checking the local network…'
      : 'Connection failed. Check the local network and try again.';

  static const _actionLabels = <String, String>{
    'lock.screen': 'Computer locked',
    'media.play-pause': 'Playback updated',
    'media.previous': 'Previous track requested',
    'media.next': 'Next track requested',
    'audio.volume.up': 'Volume increased',
    'audio.volume.down': 'Volume decreased',
    'audio.volume.set': 'Volume updated',
    'audio.mute.toggle': 'Mute toggled',
    'power.profile.power-saver': 'Power saver profile selected',
    'power.profile.balanced': 'Balanced profile selected',
    'power.profile.performance': 'Performance profile selected',
  };

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _pairingCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectedComputer = _pairingTarget;
    if (_pairingConfirmed && connectedComputer != null) {
      return ConnectedComputerPage(
        computer: connectedComputer,
        busyAction: _busyAction,
        connectionState: _connectionState,
        connectionMessage: _connectionMessage,
        lastHeartbeatAt: _lastHeartbeatAt,
        desktopStatus: _desktopStatus,
        selectedMediaPlayer: _selectedMediaPlayer,
        onSelectMediaPlayer: (player) =>
            setState(() => _selectedMediaPlayer = player),
        onRefresh: () async {
          await _sendHeartbeat();
          await _refreshDesktopStatus();
        },
        onAction: _sendAction,
        onSetVolume: (value) =>
            _sendAction('audio.volume.set', volumePercent: value),
        onSendClipboard: _sendPhoneClipboard,
        onReceiveClipboard: _receiveDesktopClipboard,
        onForget: _forgetPairing,
      );
    }

    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const OmarchyWordmark(), centerTitle: false),
      body: OmarchySurfaceBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 28),
            children: [
              Text(
                'LOCAL LINK // 01',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontFamily: 'monospace',
                  letterSpacing: 1.2,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Connect to your\nOmarchy desktop',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Enable pairing on your computer, then search here. Compare its certificate fingerprint before entering the code.',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 28),
              Card(
                child: ListTile(
                  onTap: () =>
                      setState(() => _pairingEnabled = !_pairingEnabled),
                  title: const Text('Search from this phone'),
                  subtitle: Text(
                    _pairingEnabled
                        ? 'Ready to search for computers on this network'
                        : 'Enable to search for computers on this network',
                  ),
                  trailing: _OmarchySwitch(
                    value: _pairingEnabled,
                    onChanged: (enabled) =>
                        setState(() => _pairingEnabled = enabled),
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
                  style: TextStyle(color: colors.error),
                ),
              ],
              if (!_isSearching &&
                  _hasSearched &&
                  _searchError == null &&
                  _computers.isEmpty) ...[
                const SizedBox(height: 22),
                Text(
                  'NO COMPUTERS FOUND',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontFamily: 'monospace',
                    letterSpacing: 1.1,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Keep Pairing mode enabled on the desktop. Discovery uses UDP 45454; the TLS pairing step uses TCP 45455. Guest Wi-Fi isolation or a VPN can block discovery even when both devices use the same Wi-Fi.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
              if (!_isSearching &&
                  _searchError == null &&
                  _computers.isNotEmpty) ...[
                const SizedBox(height: 26),
                Text(
                  'COMPUTERS FOUND',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontFamily: 'monospace',
                    letterSpacing: 1.1,
                    color: colors.primary,
                  ),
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
                const SizedBox(height: 20),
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
                        Text(
                          'Certificate fingerprint',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          _formatFingerprint(_pairingTarget!.tlsFingerprint),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontFamily: 'monospace'),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _fingerprintConfirmed,
                          onChanged: _isPairing
                              ? null
                              : (value) => setState(
                                  () => _fingerprintConfirmed = value == true,
                                ),
                          title: const Text(
                            'I compared it with the fingerprint on my computer',
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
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
                          Text(
                            _pairingError!,
                            style: TextStyle(color: colors.error),
                          ),
                        ],
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _isPairing || !_fingerprintConfirmed
                              ? null
                              : _submitPairingCode,
                          icon: _isPairing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.link),
                          label: Text(_isPairing ? 'Connecting…' : 'Connect'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            );
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.devices_outlined),
            label: 'Connection',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _OmarchySwitch extends StatelessWidget {
  const _OmarchySwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      toggled: value,
      label: 'Search from this phone',
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(3),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 48,
          height: 26,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? colors.primary : colors.surfaceContainerHighest,
            border: Border.all(color: colors.outline),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Align(
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: value ? colors.onPrimary : colors.onSurfaceVariant,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
