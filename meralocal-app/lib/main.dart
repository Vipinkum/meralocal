import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/session.dart';
import 'core/theme.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/language_screen.dart';
import 'screens/login_screen.dart';
import 'screens/worker/worker_shell.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => Session()..load(),
      child: const MeraLocalApp(),
    ),
  );
}

class MeraLocalApp extends StatelessWidget {
  const MeraLocalApp({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();

    return MaterialApp(
      title: 'Mera Local',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => Directionality(
        textDirection: session.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: AppBackground(child: child ?? const SizedBox.shrink()),
      ),
      home: const _Gate(),
    );
  }
}

/// Decides the first screen: language, then login, then the Customer or Worker app.
class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();

    if (!s.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.green)));
    }
    if (!s.languageChosen) return const LanguageScreen(firstRun: true);
    if (!s.loggedIn) return const LoginScreen();
    return s.isWorker ? const WorkerShell() : const CustomerShell();
  }
}
