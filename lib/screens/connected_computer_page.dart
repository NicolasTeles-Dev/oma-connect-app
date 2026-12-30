import 'package:flutter/material.dart';

import '../models/discovered_computer.dart';
import '../widgets/omarchy_surface_background.dart';
import 'settings_page.dart';

class ConnectedComputerPage extends StatelessWidget {
  const ConnectedComputerPage({
    super.key,
    required this.computer,
    required this.busyAction,
    required this.connectionState,
    required this.connectionMessage,
    required this.lastHeartbeatAt,
    required this.desktopStatus,
    required this.selectedMediaPlayer,
    required this.onSelectMediaPlayer,
    required this.onRefresh,
    required this.onAction,
    required this.onSetVolume,
    required this.onSendClipboard,
    required this.onReceiveClipboard,
    required this.onForget,
  });

  final DiscoveredComputer computer;
  final String? busyAction;
  final String connectionState;
  final String? connectionMessage;
  final DateTime? lastHeartbeatAt;
  final Map<String, dynamic> desktopStatus;
  final String? selectedMediaPlayer;
  final ValueChanged<String?> onSelectMediaPlayer;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String action) onAction;
  final Future<void> Function(int volumePercent) onSetVolume;
  final Future<void> Function() onSendClipboard;
  final Future<void> Function() onReceiveClipboard;
  final Future<void> Function() onForget;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final monoStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      fontFamily: 'monospace',
      letterSpacing: 1.1,
      color: colors.primary,
    );
    return Scaffold(
      appBar: AppBar(title: const OmarchyWordmark()),
      body: OmarchySurfaceBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
            children: [
              Text('SESSION // LOCAL 01', style: monoStyle),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.circle,
                            size: 10,
                            color: connectionState == 'connected'
                                ? colors.primary
                                : connectionState == 'checking'
                                ? colors.tertiary
                                : colors.error,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            switch (connectionState) {
                              'connected' => 'COMPUTER ONLINE',
                              'checking' => 'CHECKING CONNECTION',
                              _ => 'COMPUTER OFFLINE',
                            },
                            style: monoStyle?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Refresh connection',
                            onPressed: onRefresh,
                            icon: const Icon(Icons.sync),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        computer.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'NODE ${computer.address.address} : ${computer.port}',
                        style: monoStyle?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (connectionMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          connectionMessage!,
                          style: TextStyle(color: colors.error),
                        ),
                      ],
                      if (lastHeartbeatAt != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Last confirmed ${TimeOfDay.fromDateTime(lastHeartbeatAt!).format(context)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('QUICK ACTIONS', style: monoStyle),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.play_arrow,
                      label: 'Play / pause',
                      action: 'media.play-pause',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.volume_off_outlined,
                      label: 'Mute',
                      action: 'audio.mute.toggle',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.lock_outline,
                      label: 'Lock',
                      action: 'lock.screen',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Text('DESKTOP // STATUS', style: monoStyle),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Volume: ${desktopStatus['volumePercent'] == null ? 'Unavailable' : '${desktopStatus['volumePercent']}%'}',
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Output: ${desktopStatus['muted'] == true
                            ? 'Muted'
                            : desktopStatus['muted'] == false
                            ? 'On'
                            : 'Unavailable'}',
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Power: ${desktopStatus['powerProfile'] ?? 'Unavailable'}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text('MEDIA // PLAYER', style: monoStyle),
              const SizedBox(height: 8),
              if (desktopStatus['mediaPlayers'] is List &&
                  (desktopStatus['mediaPlayers'] as List).isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: selectedMediaPlayer,
                  decoration: const InputDecoration(
                    labelText: 'Control media player',
                  ),
                  items: (desktopStatus['mediaPlayers'] as List)
                      .whereType<String>()
                      .map(
                        (player) => DropdownMenuItem(
                          value: player,
                          child: Text(
                            player.replaceFirst('org.mpris.MediaPlayer2.', ''),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onSelectMediaPlayer,
                ),
                const SizedBox(height: 8),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'No MPRIS players found',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.skip_previous,
                      label: 'Previous',
                      action: 'media.previous',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.play_arrow,
                      label: 'Play / pause',
                      action: 'media.play-pause',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.skip_next,
                      label: 'Next',
                      action: 'media.next',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text('AUDIO // OUTPUT', style: monoStyle),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.remove,
                      label: 'Volume −5%',
                      action: 'audio.volume.down',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.volume_off_outlined,
                      label: 'Mute',
                      action: 'audio.mute.toggle',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.add,
                      label: 'Volume +5%',
                      action: 'audio.volume.up',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                ],
              ),
              _DesktopVolumeSlider(
                volumePercent: desktopStatus['volumePercent'] as int?,
                enabled: connectionState == 'connected' && busyAction == null,
                onSetVolume: onSetVolume,
              ),
              const SizedBox(height: 22),
              Text('CLIPBOARD // LOCAL', style: monoStyle),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busyAction == null ? onSendClipboard : null,
                      icon: const Icon(Icons.upload),
                      label: const Text('Phone → desktop'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busyAction == null ? onReceiveClipboard : null,
                      icon: const Icon(Icons.download),
                      label: const Text('Desktop → phone'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text('POWER // PROFILE', style: monoStyle),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.battery_saver_outlined,
                      label: 'Power saver',
                      action: 'power.profile.power-saver',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.balance,
                      label: 'Balanced',
                      action: 'power.profile.balanced',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionTile(
                      icon: Icons.speed,
                      label: 'Performance',
                      action: 'power.profile.performance',
                      busyAction: busyAction,
                      onAction: onAction,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text('SESSION // SECURITY', style: monoStyle),
              const SizedBox(height: 8),
              _ActionTile(
                icon: Icons.lock_outline,
                label: busyAction == 'lock.screen'
                    ? 'Locking computer…'
                    : 'Lock computer',
                action: 'lock.screen',
                busyAction: busyAction,
                onAction: onAction,
                wide: true,
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: busyAction == null
                    ? () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Remove this computer?'),
                            content: const Text(
                              'This removes the saved token from this phone and asks the computer to revoke it.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Remove computer'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) await onForget();
                      }
                    : null,
                icon: const Icon(Icons.link_off),
                label: const Text('Forget computer'),
              ),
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

class _DesktopVolumeSlider extends StatefulWidget {
  const _DesktopVolumeSlider({
    required this.volumePercent,
    required this.enabled,
    required this.onSetVolume,
  });

  final int? volumePercent;
  final bool enabled;
  final Future<void> Function(int volumePercent) onSetVolume;

  @override
  State<_DesktopVolumeSlider> createState() => _DesktopVolumeSliderState();
}

class _DesktopVolumeSliderState extends State<_DesktopVolumeSlider> {
  int _draft = 0;
  bool _dragging = false;
  bool _committing = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.volumePercent?.clamp(0, 100).toInt() ?? 0;
  }

  @override
  void didUpdateWidget(covariant _DesktopVolumeSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && !_committing && widget.volumePercent != null) {
      _draft = widget.volumePercent!.clamp(0, 100).toInt();
    }
  }

  Future<void> _commit(double value) async {
    final target = value.round();
    setState(() {
      _draft = target;
      _dragging = false;
      _committing = true;
    });
    try {
      await widget.onSetVolume(target);
    } finally {
      if (mounted) {
        setState(() {
          _committing = false;
          _draft = widget.volumePercent?.clamp(0, 100).toInt() ?? target;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final volumeAvailable = widget.volumePercent != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
          child: Text(
            volumeAvailable
                ? 'Output volume · $_draft%'
                : 'Output volume unavailable',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Slider(
          value: _draft.toDouble(),
          min: 0,
          max: 100,
          divisions: 100,
          label: '$_draft%',
          onChanged: widget.enabled && volumeAvailable
              ? (value) => setState(() {
                  _dragging = true;
                  _draft = value.round();
                })
              : null,
          onChangeEnd: widget.enabled && volumeAvailable ? _commit : null,
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.action,
    required this.busyAction,
    required this.onAction,
    this.wide = false,
  });

  final IconData icon;
  final String label;
  final String action;
  final String? busyAction;
  final Future<void> Function(String action) onAction;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final isBusy = busyAction == action;
    return OutlinedButton(
      onPressed: busyAction == null ? () => onAction(action) : null,
      style: OutlinedButton.styleFrom(
        minimumSize: Size(0, wide ? 54 : 76),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      ),
      child: wide
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isBusy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(icon),
                const SizedBox(width: 8),
                Text(label),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isBusy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(icon),
                const SizedBox(height: 5),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
    );
  }
}
