import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/session.dart';
import '../core/theme.dart';
import 'language_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final name = (s.user?['name'] ?? '').toString();
    final phone = (s.user?['phone'] ?? '').toString();

    return Column(
      children: [
        GradientHeader(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('profile'), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.orange,
                    child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.charcoal)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('+91 $phone', style: const TextStyle(color: Color(0xFFC9DDD6), fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  StatusChip(label: s.t(s.isWorker ? 'worker' : 'customer')),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              GlassCard(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LanguageScreen())),
                child: Row(
                  children: [
                    const RoundIcon(icon: Icons.language_rounded),
                    const SizedBox(width: 14),
                    Expanded(child: Text(s.t('change_language'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassCard(
                onTap: () => context.read<Session>().logout(),
                child: Row(
                  children: [
                    const RoundIcon(icon: Icons.logout_rounded, bg: AppColors.sand),
                    const SizedBox(width: 14),
                    Expanded(child: Text(s.t('logout'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
