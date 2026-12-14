import 'package:flutter/material.dart';
import 'package:ismailmagdy/core/theme/app_colors.dart';
import 'package:ismailmagdy/portfolio/presentation/components/estimator/project_estimator_floating.dart';
import 'package:ismailmagdy/portfolio/presentation/components/mascot/interactive_pixel_mascot.dart';
import 'package:ismailmagdy/portfolio/presentation/screens/splash_screen.dart';

class Portfolio extends StatefulWidget {
  const Portfolio({super.key});

  @override
  State<Portfolio> createState() => _PortfolioState();
}

class _PortfolioState extends State<Portfolio> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "ismailmagdy",
    debugShowCheckedModeBanner: false,
    navigatorKey: _navigatorKey,
    home: const SplashScreen(),
    builder: (context, child) => Stack(
      children: [
        ?child,
        ProjectEstimatorFloating(
          accentColor: AppColors.primary,
          navigatorKey: _navigatorKey,
        ),
        const InteractivePixelMascot(
          primaryColor: AppColors.primary,
          accentColor: AppColors.primaryRedesign,
        ),
      ],
    ),
  );
}
