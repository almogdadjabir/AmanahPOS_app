import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/main_screen/data/nav_tab.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The tab bar: the design system's floating pill driven by the navigation
/// bloc. "More" opens the settings hub instead of switching tab.
class NavShell extends StatelessWidget {
  final List<NavTab> tabs;
  final NavigationState state;

  const NavShell({super.key, required this.tabs, required this.state});

  /// Space a scrolling tab leaves at its bottom (above the safe area) so its
  /// last row clears the pill: pill 64 + top gap 12 + bottom gap 24.
  static const double contentHeight = 100;

  /// Exact height the bar occupies on this device, safe area included.
  static double heightOf(BuildContext context) =>
      64 + DsBottomNav.paddingOf(context).vertical;

  int _activeIndex() {
    final directFeatures = tabs
        .where((t) => !t.isMore && t.feature != null)
        .map((t) => t.feature!)
        .toSet();

    for (int i = 0; i < tabs.length; i++) {
      final tab = tabs[i];

      if (tab.isMore) {
        if (!directFeatures.contains(state.currentFeature)) return i;
      } else if (state.currentFeature == tab.feature) {
        return i;
      }
    }

    return 0;
  }

  void _onChanged(BuildContext context, int index) {
    final tab = tabs[index];
    if (tab.isMore) {
      Navigator.of(context).pushNamed(RouteStrings.settingsScreen);
      return;
    }

    final feature = tab.feature;
    if (feature == null || feature == state.currentFeature) return;

    context.read<NavigationBloc>().add(NavigationFeatureSelected(feature));
  }

  @override
  Widget build(BuildContext context) {
    return DsBottomNav(
      selectedIndex: _activeIndex(),
      onChanged: (i) => _onChanged(context, i),
      items: [
        for (final tab in tabs)
          DsBottomNavItem(
            icon: tab.icon,
            activeIcon: tab.isMore ? null : tab.activeIcon,
            label: tab.label,
            badge: tab.showPremiumIndicator ? '•' : null,
          ),
      ],
    );
  }
}
