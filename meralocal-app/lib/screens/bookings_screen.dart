import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/loader.dart';
import 'worker/job_detail_screen.dart';

/// Customer: "My Bookings". Worker: "My Jobs" (jobs the worker has accepted).
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.workerMode});

  final bool workerMode;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  String _status = 'all';
  late Future<List<dynamic>> _future;

  List<String> get _filters => widget.workerMode
      ? ['all', 'confirmed', 'in_progress', 'completed']
      : ['all', 'pending', 'confirmed', 'in_progress', 'completed', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<List<dynamic>> _fetch() async {
    final res = await context.read<Session>().api.get('/bookings', query: _status == 'all' ? null : {'status': _status});
    return res['data'] as List<dynamic>;
  }

  void _reload() => setState(() => _future = _fetch());

  String _title(Session s, Map b) {
    final items = (b['items'] as List?) ?? const [];
    return items.map((i) => '${(i as Map)['quantity']} ${s.localName(i)}').join(' + ');
  }

  Future<void> _cancel(Map b) async {
    try {
      await context.read<Session>().api.post('/bookings/${b['id']}/cancel');
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _rate(Map b) async {
    final rating = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(context.read<Session>().t('rate_worker')),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(i),
                    icon: const Icon(Icons.star_rounded, color: AppColors.orange, size: 34),
                    tooltip: '$i',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (rating == null || !mounted) return;

    try {
      final api = context.read<Session>().api;
      for (final w in (b['workers'] as List)) {
        await api.post('/bookings/${b['id']}/review', {'worker_id': (w as Map)['id'], 'rating': rating});
      }
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();

    return Column(
      children: [
        GradientHeader(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t(widget.workerMode ? 'my_jobs' : 'my_bookings'),
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in _filters)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: GestureDetector(
                          onTap: () {
                            _status = f;
                            _reload();
                          },
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: f == _status ? AppColors.orange : const Color(0x26FFFFFF),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: f == _status ? AppColors.orange : const Color(0x3DFFFFFF)),
                            ),
                            child: Text(s.t(f),
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: f == _status ? AppColors.charcoal : Colors.white)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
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
              final bookings = snap.data!;
              if (bookings.isEmpty) {
                return Center(child: Text(s.t('nothing_here'), style: const TextStyle(color: AppColors.muted)));
              }
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: bookings.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, i) => _bookingCard(s, bookings[i] as Map),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _bookingCard(Session s, Map b) {
    final status = b['status'] as String;
    final date = DateTime.tryParse((b['start_date'] ?? '').toString());
    final canCancel = !widget.workerMode && (status == 'pending' || status == 'confirmed');
    final canRate = !widget.workerMode && status == 'completed';

    return GlassCard(
      onTap: widget.workerMode
          ? () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => JobDetailScreen(bookingId: b['id'] as int)));
              _reload();
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RoundIcon(icon: b['type'] == 'team' ? Icons.groups_rounded : Icons.handyman_outlined, bg: AppColors.sand),
              const SizedBox(width: 12),
              Expanded(child: Text(_title(s, b), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              StatusChip(label: s.t(status), warn: status == 'pending' || status == 'cancelled' || status == 'rejected'),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _meta(Icons.calendar_today_outlined, date == null ? '-' : '${DateFormat('d MMM').format(date)} · ${b['days']} ${s.t('days_short')}'),
              if ((b['address_text'] ?? '').toString().isNotEmpty) _meta(Icons.place_outlined, b['address_text'].toString()),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t('estimated_cost'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
                    Text('₹${NumberFormat.decimalPattern('en_IN').format(b['estimated_amount'] ?? 0)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              if (canCancel) OutlinedButton(onPressed: () => _cancel(b), child: Text(s.t('cancel_booking'))),
              if (canRate)
                FilledButton(
                  onPressed: () => _rate(b),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.green),
                  child: Text(s.t('rate_worker')),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
      ],
    );
  }
}
