import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme.dart';
import 'screens/shell_screen.dart';
import 'screens/login_screen.dart';
import 'core/config.dart';

class StrikePotApp extends StatelessWidget {
  const StrikePotApp({super.key});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const ShellScreen()),
        GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ],
    );
    return MaterialApp.router(
      title: 'StrikePot',
      debugShowCheckedModeBanner: false,
      theme: StrikePotTheme.dark,
      routerConfig: router,
    );
  }
}
