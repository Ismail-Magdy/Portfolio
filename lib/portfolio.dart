import 'package:flutter/material.dart';
import 'package:ismailmagdy/core/theme/app_colors.dart';
import 'package:ismailmagdy/portfolio/presentation/components/mascot/interactive_pixel_mascot.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/winter_snow_overlay.dart';
import 'package:ismailmagdy/portfolio/presentation/screens/splash_screen.dart';

class Portfolio extends StatelessWidget {
  const Portfolio({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "ismailmagdy",
    debugShowCheckedModeBanner: false,
    home: const SplashScreen(),
    builder: (context, child) => Stack(
      children: [
        ?child,
        // Winter snow: renders nothing outside Dec 21 – Mar 20 or while off
        // Sits below the mascot so the mascot keeps its own drag gestures
        const Positioned.fill(child: WinterSnowOverlay()),
        const InteractivePixelMascot(
          primaryColor: AppColors.primary,
          accentColor: AppColors.primaryRedesign,
        ),
      ],
    ),
  );
}
