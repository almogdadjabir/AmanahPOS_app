import 'package:flutter/material.dart';

import '../../amana_design_system.dart';

enum DsTabBarItemState { normal, active }

class DsTabBarItem {
  const DsTabBarItem({required this.icon, required this.label, this.badge});

  final IconData icon;
  final String label;
  final String? badge;

  bool get hasBadge => badge != null;
}

class DsTabBar extends StatelessWidget {
  const DsTabBar({
    required this.items,
    required this.selectedIndex,
    required this.onItemTap,
    required this.aiTitle,
    this.showAi = false,
    this.aiActive = false,
    this.onAiTap,
    super.key,
  });

  final List<DsTabBarItem> items;
  final int selectedIndex;
  final ValueChanged<int> onItemTap;

  final bool showAi;
  final bool aiActive;
  final String aiTitle;
  final VoidCallback? onAiTap;

  @override
  Widget build(BuildContext context) {
    final isTwoItems = items.length == 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: [
            if (isTwoItems)
              SizedBox(
                width: constraints.maxWidth * 0.5,
                child: _TabBarItems(
                  items: items,
                  selectedIndex: selectedIndex,
                  onItemTap: onItemTap,
                ),
              )
            else
              Expanded(
                child: _TabBarItems(
                  items: items,
                  selectedIndex: selectedIndex,
                  onItemTap: onItemTap,
                ),
              ),
            if (showAi) ...[
              if (isTwoItems) const Spacer() else DsGap.h(context.ds.space.xs2),
              _AiTab(isActive: aiActive, onTap: onAiTap, title: aiTitle),
            ],
          ],
        );
      },
    );
  }
}

class _TabBarItems extends StatelessWidget {
  const _TabBarItems({required this.items, required this.selectedIndex, required this.onItemTap});

  final List<DsTabBarItem> items;
  final int selectedIndex;
  final ValueChanged<int> onItemTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Container(
      height: ds.space(64),
      padding: EdgeInsets.all(ds.space.xs2),
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundElevated,
        borderRadius: BorderRadius.circular(ds.radius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Each tab wants a fixed 72pt, which overflows once the row runs out
          // of width; Flexible lets them give ground instead.
          for (var index = 0; index < items.length; index++)
            Flexible(
              child: _TabItem(
                item: items[index],
                isActive: index == selectedIndex,
                onTap: () => onItemTap(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.item, required this.isActive, required this.onTap});

  final DsTabBarItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Semantics(
      container: true,
      button: true,
      selected: isActive,
      child: DsPressable(
        onPressed: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: ds.space(72),
              height: ds.space(56),
              padding: EdgeInsets.all(ds.space.xs2),
              decoration: BoxDecoration(
                color: isActive
                    ? ds.brand.brandBackgroundPrimary
                    : ds.color.globalBackgroundElevated,
                borderRadius: BorderRadius.circular(ds.radius.full),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DsPlainIcon(
                    item.icon,
                    size: ds.space.xl3,
                    color: isActive
                        ? ds.color.globalForegroundOnAccent
                        : ds.color.globalForegroundSecondary,
                  ),
                  DsText.caption2(
                    item.label,
                    color: isActive
                        ? ds.color.globalForegroundOnAccent
                        : ds.color.globalForegroundPrimary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            if (item.hasBadge)
              PositionedDirectional(
                top: ds.space(-11),
                end: ds.space(-8),
                child: _Badge(label: item.badge!),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: ds.space.xs, vertical: ds.space.xs2),
      decoration: BoxDecoration(
        color: ds.color.accentPinkBackgroundPrimary,
        borderRadius: BorderRadius.circular(ds.radius.full),
      ),
      child: DsText.caption2(label, color: ds.color.globalForegroundOnAccent, maxLines: 1),
    );
  }
}

class _AiTab extends StatelessWidget {
  const _AiTab({required this.isActive, required this.onTap, required this.title});

  final bool isActive;
  final VoidCallback? onTap;
  final String title;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      selected: isActive,
      child: DsPressable(
        onPressed: onTap,
        child: Container(
          width: ds.space(56),
          height: ds.space(56),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: isActive
                ? RadialGradient(
                    center: Alignment(-0.75, -0.75),
                    radius: 1.25,
                    colors: [
                      ds.color.accentVioletForegroundPrimary,
                      ds.color.accentVioletBackgroundPrimary,
                      ds.color.accentSkyForegroundPrimary,
                      ds.color.accentVioletForegroundPrimary,
                    ],
                    stops: [0.0, 0.25, 0.68, 1.0],
                  )
                : null,
            color: isActive ? null : ds.color.globalBackgroundElevated,
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: ds.color.accentVioletBackgroundPrimary,
                      offset: Offset.zero,
                      blurRadius: 8,
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: ds.space.xs),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DsPlainIcon(
                  PhosphorIconsFill.sparkle,
                  size: ds.space.xl,
                  color: isActive
                      ? ds.color.globalForegroundOnAccent
                      : ds.color.globalForegroundSecondary,
                ),
                DsGap.v(ds.space.xs2),
                Flexible(
                  child: DsText.caption2(
                    title,
                    color: isActive
                        ? ds.color.globalForegroundOnAccent
                        : ds.color.globalForegroundPrimary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
