import 'package:airgap/design/app_tokens.dart';
import 'package:airgap/presentation/diagnostics_sheet.dart';
import 'package:airgap/presentation/home_screen.dart';
import 'package:airgap/presentation/local_context_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/context',
      builder: (context, state) => const LocalContextScreen(),
    ),
    GoRoute(
      path: '/diagnostics',
      builder: (context, state) => const DiagnosticsSheet(),
    ),
  ],
);

class AirgapApp extends StatelessWidget {
  const AirgapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AIRGAP',
      debugShowCheckedModeBanner: false,
      theme: AppTokens.theme,
      routerConfig: _router,
    );
  }
}
