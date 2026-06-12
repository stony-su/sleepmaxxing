import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

class SlimNavBar extends StatelessWidget {
  final String currentRoute;
  const SlimNavBar({super.key, required this.currentRoute});

  static const items = [
    (route: '/sleep', icon: Icons.nightlight_round, label: 'Sleep'),
    (route: '/stats', icon: Icons.insights, label: 'Stats'),
    (route: '/library', icon: Icons.menu_book, label: 'Library'),
    (route: '/settings', icon: Icons.settings, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          height: 56,
          color: Palette.night700.withValues(alpha: 0.75),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final item in items)
                IconButton(
                  tooltip: item.label,
                  icon: Icon(item.icon,
                      color: currentRoute == item.route
                          ? Palette.candleGold
                          : Palette.textSecondary),
                  onPressed: () => context.go(item.route),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
