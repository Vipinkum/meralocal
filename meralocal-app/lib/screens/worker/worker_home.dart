import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/loader.dart';
import 'job_detail_screen.dart';

class _Dash {
  _Dash(this.jobs, this.earnings);

  final List<dynamic> jobs;
  final Map earnings;
}

class WorkerHome extends StatefulWidget {
  const WorkerHome({super.key});

  @override
  State<WorkerHome> createState() => _WorkerHomeState();
}

class _WorkerHomeState extends State<WorkerHome> {
  late Future<_Dash> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<_Dash> _fetch() async {
    final s = context.read<Session>();
    await s.refreshUser();
    final jobs = await s.api.get('/worker/jobs');
    final earnings = await s.api.get('/worker/earnings');
    return _Dash(jobs['data'] as List<dynamic>, earnings as Map);
  }

  void _reload() => setState(() => _future = _fetch());

  Future<void> _toggle(bool value) async {
    final s = context.read<Session>();
    try {
      await s.api.post('/worker/availability', {'is_available': value});
      await s.refreshUser();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _respond(Map job, String action) async {
    try {
      await context.read<Session>().api.post('/bookings/${job['id']}/$action');
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final profile = (s.user?['worker_profile'] as Map?) ?? const {};
    final available = profile['is_available'] == true;
    final verified = profile['verification_status'] == 'verified';
    final firstName = (s.user?['name'] ?? '').toString();

    return Column(
      children: [
        GradientHeader(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('good_morning'), style: const TextStyle(color: Color(0xFFC9DDD6), fontSize: 14, fontWeight: FontWeight.w600)),
              Text('${s.t('namaste')} $firstName',
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0x26FFFFFF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0x47FFFFFF)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.t('your_availability'), style: const TextStyle(color: Color(0xFFC9DDD6), fontSize: 12, fontWeight: FontWeight.w700)),
                          Text(available ? s.t('available') : s.t('not_available'),
                              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                          if (available)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(s.t('ready_for_work'),
                                  style: const TextStyle(color: Color(0xFFC9DDD6), fontSize: 13, fontWeight: FontWeight.w600, height: 1.35)),
                            ),
                        ],
                      ),
                    ),
                    Switch(
                      value: available,
                      onChanged: _toggle,
                      activeColor: Colors.white,
                      activeTrackColor: AppColors.orange,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<_Dash>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: AppColors.green));
              }
              if (snap.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(snap.error is Exception ? snap.error.toString() : s.t('error_generic')),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: _reload, child: Text(s.t('retry'))),
                    ],
                  ),
                );
              }
              final d = snap.data!;
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (!verified)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: GlassCard(
                          borderColor: AppColors.orange,
                          child: Row(
                            children: [
                              const Icon(Icons.hourglass_top_rounded, color: AppColors.warnText),
                              const SizedBox(width: 12),
                              Expanded(child: Text(s.t('approval_pending'), style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35))),
                            ],
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(child: _Stat(icon: Icons.work_outline_rounded, value: '${d.jobs.length}', label: s.t('new_job_requests'), bg: AppColors.sand)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Stat(
                            icon: Icons.trending_up_rounded,
                            value: '₹${NumberFormat.decimalPattern('en_IN').format(d.earnings['month_earnings'] ?? 0)}',
                            label: s.t('this_month'),
                            bg: AppColors.mint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(s.t('new_job_requests'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    if (d.jobs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(child: Text(s.t('nothing_here'), style: const TextStyle(color: AppColors.muted))),
                      ),
                    for (final j in d.jobs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _JobCard(
                          job: j as Map,
                          onOpen: () async {
                            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => JobDetailScreen(bookingId: j['id'] as int)));
                            _reload();
                          },
                          onAccept: () => _respond(j, 'accept'),
                          onReject: () => _respond(j, 'decline'),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label, required this.bg});

  final IconData icon;
  final String value;
  final String label;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoundIcon(icon: icon, bg: bg, size: 40),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job, required this.onOpen, required this.onAccept, required this.onReject});

  final Map job;
  final VoidCallback onOpen;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final items = (job['items'] as List?) ?? const [];
    final title = items.map((i) => '${(i as Map)['quantity']} ${s.localName(i)}').join(' + ');
    final date = DateTime.tryParse((job['start_date'] ?? '').toString());

    return GlassCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const RoundIcon(icon: Icons.bolt_rounded, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      '${date == null ? '' : DateFormat('d MMM').format(date)} · ${job['days']} ${s.t('days_short')}'
                      '${(job['address_text'] ?? '').toString().isEmpty ? '' : ' · ${job['address_text']}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              StatusChip(label: s.t('pending'), warn: true),
            ],
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(s.t('estimated_payment'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
              Text('₹${NumberFormat.decimalPattern('en_IN').format(job['estimated_amount'] ?? 0)}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: onReject, style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)), child: Text(s.t('reject')))),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: AppColors.charcoal,
                    minimumSize: const Size(0, 48),
                  ),
                  child: Text(s.t('accept_job'), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
