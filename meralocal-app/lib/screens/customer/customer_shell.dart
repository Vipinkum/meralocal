import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../widgets/glass_nav.dart';
import '../bookings_screen.dart';
import '../profile_screen.dart';
import 'customer_home.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const CustomerHome(),
          // Rebuilt every time the tab is opened so it always shows fresh bookings.
          _index == 1 ? const BookingsScreen(workerMode: false) : const SizedBox.shrink(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: GlassNavBar(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
        items: [
          NavItem(Icons.home_rounded, s.t('home')),
          NavItem(Icons.event_available_rounded, s.t('bookings')),
          NavItem(Icons.person_rounded, s.t('profile')),
        ],
      ),
    );
  }
}
