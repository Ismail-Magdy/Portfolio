import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:ismailmagdy/portfolio/presentation/components/nav_bar/widgets/logo_widget.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_surface_registry.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_toggle_button.dart';

class NavBarMobileView extends StatelessWidget {
  const NavBarMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const .only(top: 20, left: 24, right: 24),
        child: Row(
          children: [
            SnowSurface(
              id: 'navbar-mobile-logo',
              config: const SnowSurfaceConfig(horizontalInset: 14, maxDepth: 7),
              child: Container(
                height: 64,
                width: 64,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  shape: .circle,
                  border: .all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: const Center(child: LogoWidget()),
                  ),
                ),
              ),
            ),
            // Winter snow toggle (only rendered Dec 21 – Mar 20)
            const SnowToggleButton(size: 44, padding: .only(left: 12)),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
