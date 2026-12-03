import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/loader.dart';

/// One job: details plus the buttons the worker can press at this stage.
class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({super.key, required this.bookingId});

  final int bookingId;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late Future<Map> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<Map> _fetch() async {
    final res = await context.read<Session>().api.get('/bookings/${widget.bookingId}');
    return res['data'] as Map;
  }

  Future<void> _act(String action, [Map<String, dynamic>? body]) async {
    setState(() => _busy = true);
    try {
      await context.read<Session>().api.post('/bookings/${widget.bookingId}/$action', body);
      if (!mounted) return;
      if (action == 'decline') {
        Navigator.of(context).pop();
        return;
      }
      setState(() => _future = _fetch());
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 22),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  tooltip: 'Back',
                ),
                Text(s.t('job_details'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<Map>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.green));
                }
                if (snap.hasError) {
                  return Center(child: Text(snap.error is Exception ? snap.error.toString() : s.t('error_generic')));
                }
                return _body(s, snap.data!);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(Session s, Map b) {
    final status = b['status'] as String;
    final me = s.userId;
    final workers = (b['workers'] as List?) ?? const [];
    final assigned = workers.any((w) => (w as Map)['id'] == me);
    final items = (b['items'] as List?) ?? const [];
    final title = items.map((i) => '${(i as Map)['quantity']} ${s.localName(i)}').join(' + ');
    final date = DateTime.tryParse((b['start_date'] ?? '').toString());
    final customer = (b['customer'] as Map?) ?? const {};
    final phone = customer['phone'];

    final buttons = <Widget>[];
    if (status == 'pending' && !assigned) {
      buttons.add(Row(
        children: [
          Expanded(child: GlassButton(label: s.t('reject'), onPressed: _busy ? null : () => _act('decline'))),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: OrangeButton(label: s.t('accept_job'), icon: Icons.check_rounded, loading: _busy, onPressed: () => _act('accept')),
          ),
        ],
      ));
    } else if (assigned && status == 'confirmed') {
      buttons.add(OrangeButton(label: s.t('start_work'), loading: _busy, onPressed: () => _act('start')));
    } else if (assigned && status == 'in_progress') {
      buttons.add(OrangeButton(label: s.t('complete_work'), loading: _busy, onPressed: () => _act('complete')));
    } else if (assigned && status == 'completed') {
      buttons.add(Row(
        children: [
          Expanded(child: GlassButton(label: s.t('paid_cash'), onPressed: _busy ? null : () => _act('paid', {'method': 'cash'}))),
          const SizedBox(width: 10),
          Expanded(child: GlassButton(label: s.t('paid_upi'), onPressed: _busy ? null : () => _act('paid', {'method': 'upi'}))),
        ],
      ));
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.2))),
            StatusChip(label: s.t(status), warn: status == 'pending'),
          ],
        ),
        const SizedBox(height: 14),
        GlassCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.orange,
                child: Text(((customer['name'] ?? '?') as String).characters.first.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.charcoal)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t('customer'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
                    Text((customer['name'] ?? '').toString(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    if (phone != null) Text('+91 $phone', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Info(label: s.t('start_date'), value: date == null ? '-' : DateFormat('EEE, d MMM').format(date))),
            const SizedBox(width: 12),
            Expanded(child: _Info(label: s.t('days'), value: '${b['days']} · ${b['start_time']}')),
          ],
        ),
        if ((b['address_text'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 12),
          _Info(label: s.t('work_place'), value: b['address_text'].toString()),
        ],
        if ((b['description'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 12),
          _Info(label: s.t('work_details'), value: b['description'].toString()),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(colors: [Color(0xF21D6150), Color(0xF2123B32)]),
            boxShadow: const [BoxShadow(color: Color(0x4D123B32), blurRadius: 28, offset: Offset(0, 14))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('estimated_payment'), style: const TextStyle(color: Color(0xFFC9DDD6), fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('₹${NumberFormat.decimalPattern('en_IN').format(b['estimated_amount'] ?? 0)}',
                  style: const TextStyle(color: AppColors.orange, fontSize: 30, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        if (phone == null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.muted),
              const SizedBox(width: 10),
              Expanded(child: Text(s.t('customer_number_note'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted))),
            ],
          ),
        ],
        const SizedBox(height: 20),
        ...buttons,
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
