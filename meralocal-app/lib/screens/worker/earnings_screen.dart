import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/loader.dart';

class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    String money(dynamic v) => '₹${NumberFormat.decimalPattern('en_IN').format(v ?? 0)}';

    return Loader<Map>(
      load: () async => (await context.read<Session>().api.get('/worker/earnings')) as Map,
      builder: (context, d, reload) {
        final history = (d['history'] as List?) ?? const [];

        return Column(
          children: [
            GradientHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('earnings'), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  Text(s.t('this_month'), style: const TextStyle(color: Color(0xFFC9DDD6), fontWeight: FontWeight.w600)),
                  Text(money(d['month_earnings']), style: const TextStyle(color: AppColors.orange, fontSize: 42, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      children: [
                        Expanded(child: _Tile(label: s.t('completed_jobs'), value: '${d['completed_jobs'] ?? 0}')),
                        const SizedBox(width: 12),
                        Expanded(child: _Tile(label: s.t('rating'), value: '${d['rating_avg'] ?? 0}', star: true)),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(s.t('payment_history'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    if (history.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(child: Text(s.t('nothing_here'), style: const TextStyle(color: AppColors.muted))),
                      ),
                    for (final h in history)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          radius: 16,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              const RoundIcon(icon: Icons.bolt_rounded),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.localName({'name_en': (h as Map)['title_en'], 'name_hi': h['title_hi']}),
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                                    Text((h['method'] ?? '-').toString().toUpperCase(),
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(money(h['amount']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 3),
                                  StatusChip(label: h['status'] == 'paid' ? s.t('paid') : s.t('pending'), warn: h['status'] != 'paid'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, this.star = false});

  final String label;
  final String value;
  final bool star;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
          const SizedBox(height: 4),
          Row(
            children: [
              if (star) const Icon(Icons.star_rounded, color: AppColors.orange, size: 22),
              Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }
}
