import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme.dart';
import 'slim_nav_bar.dart';

/// Basic shell version. Task 19 replaces the body with the full temple scene
/// (creatures, tappable altar/obelisk/shrine, moon-phase icon).
class TempleScreen extends ConsumerWidget {
  const TempleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Palette.night900, Palette.night500],
                ),
              ),
              child: const SafeArea(
                child: Center(
                  child: Text('The temple awaits…',
                      style: TextStyle(color: Palette.textSecondary)),
                ),
              ),
            ),
          ),
          const SlimNavBar(currentRoute: '/'),
        ],
      ),
    );
  }
}
