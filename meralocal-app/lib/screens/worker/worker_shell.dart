import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../widgets/glass_nav.dart';
import '../bookings_screen.dart';
import '../profile_screen.dart';
import 'earnings_screen.dart';
import 'worker_home.dart';

class WorkerShell extends StatefulWidget {
  const WorkerShell({super.key});

  @override
  State<WorkerShell> createState() => _WorkerShellState();
}

class _WorkerShellState extends State<WorkerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();

    // Tabs other than Home are rebuilt each time they open so the numbers are fresh.
    final pages = <Widget>[
      _index == 0 ? const WorkerHome() : const SizedBox.shrink(),
      _index == 1 ? const BookingsScreen(workerMode: true) : const SizedBox.shrink(),
      _index == 2 ? const EarningsScreen() : const SizedBox.shrink(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: GlassNavBar(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
        items: [
          NavItem(Icons.home_rounded, s.t('home')),
          NavItem(Icons.work_outline_rounded, s.t('my_jobs')),
          NavItem(Icons.account_balance_wallet_outlined, s.t('earnings')),
          NavItem(Icons.person_rounded, s.t('profile')),
        ],
      ),
    );
  }
}
