import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/focus_card.dart';

class _Dest {
  const _Dest(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _destinations = [
  _Dest('Home', Icons.home_outlined, Icons.home_rounded),
  _Dest('Sport', Icons.sports_soccer_outlined, Icons.sports_soccer),
  _Dest('Programmi', Icons.view_list_outlined, Icons.view_list_rounded),
  _Dest('Statistiche', Icons.insights_outlined, Icons.insights_rounded),
  _Dest('Profilo', Icons.person_outline_rounded, Icons.person_rounded),
];

/// Struttura di navigazione adattiva:
/// - smartphone: barra inferiore
/// - tablet: menu laterale compatto (rail)
/// - PC: barra laterale completa con logo e scorciatoie
/// - TV: menu laterale grande, navigabile col telecomando
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _go(int i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = Breakpoints.of(context, isTv: ref.watch(isTvProvider));
    final index = navigationShell.currentIndex;

    switch (kind) {
      case LayoutKind.phone:
        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: _go,
            destinations: [
              for (final d in _destinations)
                NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: d.label),
            ],
          ),
        );
      case LayoutKind.tablet:
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: _go,
                labelType: NavigationRailLabelType.all,
                leading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: SportivaLogo(size: 40, showText: false),
                ),
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: navigationShell),
            ],
          ),
        );
      case LayoutKind.desktop:
      case LayoutKind.tv:
        final tv = kind == LayoutKind.tv;
        return Scaffold(
          body: Padding(
            // Margine di sicurezza per l'overscan dei televisori.
            padding: tv ? const EdgeInsets.symmetric(horizontal: 24, vertical: 16) : EdgeInsets.zero,
            child: Row(
              children: [
                FocusTraversalGroup(
                  child: _Sidebar(index: index, onSelect: _go, tv: tv),
                ),
                Expanded(child: FocusTraversalGroup(child: navigationShell)),
              ],
            ),
          ),
        );
    }
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.index, required this.onSelect, required this.tv});

  final int index;
  final ValueChanged<int> onSelect;
  final bool tv;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Container(
      width: tv ? 240 : 264,
      color: AppColors.black,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 28),
            child: SportivaLogo(size: 38, showTagline: true),
          ),
          for (var i = 0; i < _destinations.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: FocusCard(
                autofocus: tv && i == index,
                onTap: () => onSelect(i),
                radius: 14,
                color: i == index ? AppColors.lime : Colors.transparent,
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: tv ? 16 : 13),
                child: Row(
                  children: [
                    Icon(
                      i == index ? _destinations[i].selectedIcon : _destinations[i].icon,
                      color: i == index ? AppColors.onLime : AppColors.textSecondary,
                      size: tv ? 28 : 22,
                    ),
                    const SizedBox(width: 14),
                    Text(
                      _destinations[i].label,
                      style: TextStyle(
                        fontSize: tv ? 18 : 15,
                        fontWeight: i == index ? FontWeight.w800 : FontWeight.w600,
                        color: i == index ? AppColors.onLime : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const Spacer(),
          if (!tv)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pronto ad allenarti?', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('15 minuti di calcio guidato', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => context.push('/programs/prog_football_15'),
                    child: const Text('Inizia'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (user != null)
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.surfaceHighest,
                  child: Text(
                    user.displayName.isEmpty ? '?' : user.displayName[0].toUpperCase(),
                    style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(user.isAdmin ? 'Amministratore' : 'Atleta', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
