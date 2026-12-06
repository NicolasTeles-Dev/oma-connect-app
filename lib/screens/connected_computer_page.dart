import 'package:flutter/material.dart';

import '../models/discovered_computer.dart';

class ConnectedComputerPage extends StatelessWidget {
  const ConnectedComputerPage({
    super.key,
    required this.computer,
    required this.isLocking,
    required this.onRefresh,
    required this.onLock,
    required this.onForget,
  });

  final DiscoveredComputer computer;
  final bool isLocking;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLock;
  final Future<void> Function() onForget;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Oma Connect')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          children: [
            Icon(Icons.computer_outlined, size: 72, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              computer.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Connected',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: colors.primary),
            ),
            const SizedBox(height: 32),
            Card(
              child: ListTile(
                leading: const Icon(Icons.computer_outlined),
                title: Text(computer.name),
                subtitle: Text(computer.address.address),
                trailing: const Icon(Icons.verified_outlined),
              ),
            ),
            const SizedBox(height: 24),
            Text('Actions', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.sync),
              label: const Text('Refresh connection'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: isLocking ? null : onLock,
              icon: isLocking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lock_outline),
              label: Text(isLocking ? 'Locking computer…' : 'Lock computer'),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onForget,
              icon: const Icon(Icons.link_off),
              label: const Text('Forget computer'),
            ),
          ],
        ),
      ),
    );
  }
}
