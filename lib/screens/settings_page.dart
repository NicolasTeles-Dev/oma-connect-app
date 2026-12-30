import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/omarchy_surface_background.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppThemeController.instance,
      builder: (context, _) {
        final colors = Theme.of(context).colorScheme;
        final selected = AppThemeController.instance.selected;
        return Scaffold(
          appBar: AppBar(title: const OmarchyWordmark()),
          body: OmarchySurfaceBackground(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                children: [
                  Text(
                    'PREFERENCES // 01',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontFamily: 'monospace',
                      letterSpacing: 1.2,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Settings',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose the Oma Connect color theme.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  ...OmaThemeOption.all.map((theme) {
                    final isSelected = selected.name == theme.name;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          onTap: () =>
                              AppThemeController.instance.select(theme),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          leading: _ThemeSwatches(theme: theme),
                          title: Text(theme.name),
                          subtitle: Text(
                            isSelected ? 'Current theme' : 'Apply theme',
                          ),
                          trailing: isSelected
                              ? Icon(Icons.check_circle, color: colors.primary)
                              : const Icon(Icons.chevron_right),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: 1,
            onDestinationSelected: (_) => Navigator.maybePop(context),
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
      },
    );
  }
}

class _ThemeSwatches extends StatelessWidget {
  const _ThemeSwatches({required this.theme});
  final OmaThemeOption theme;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: theme.foreground.withValues(alpha: 0.2)),
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dot(theme.accent),
            const SizedBox(width: 3),
            _dot(theme.surface),
            const SizedBox(width: 3),
            _dot(theme.foreground),
          ],
        ),
      ),
    ),
  );

  Widget _dot(Color color) => Container(
    width: 8,
    height: 14,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
