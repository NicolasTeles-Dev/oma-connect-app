import 'package:flutter/material.dart';

import '../models/discovered_computer.dart';
import '../widgets/omarchy_surface_background.dart';

class ConnectedComputerPage extends StatelessWidget {
  const ConnectedComputerPage({
    super.key,
    required this.computer,
    required this.busyAction,
    required this.onRefresh,
    required this.onAction,
    required this.onForget,
  });

  final DiscoveredComputer computer;
  final String? busyAction;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String action) onAction;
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
                          Icon(Icons.circle, size: 10, color: colors.primary),
                          const SizedBox(width: 8),
                          Text(
                            'COMPUTER ONLINE',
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Text('MEDIA // PLAYER', style: monoStyle),
              const SizedBox(height: 8),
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
                onPressed: busyAction == null ? onForget : null,
                icon: const Icon(Icons.link_off),
                label: const Text('Forget computer'),
              ),
            ],
          ),
        ),
      ),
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
