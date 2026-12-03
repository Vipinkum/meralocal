import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/loader.dart';

/// Book one worker (when [worker] is given) or a whole labour team (when it is null).
class BookScreen extends StatefulWidget {
  const BookScreen({super.key, required this.categories, this.worker});

  final List<dynamic> categories;
  final Map? worker;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  late int _days;
  final _address = TextEditingController();
  final _details = TextEditingController();
  bool _busy = false;

  // Team booking: category id -> number of workers.
  final Map<int, int> _counts = {};
  // Individual booking: index of the chosen service in worker['categories'].
  int _serviceIndex = 0;

  bool get _isTeam => widget.worker == null;

  @override
  void initState() {
    super.initState();
    _date = DateTime.now().add(const Duration(days: 1));
    _days = _isTeam ? 7 : 1;

    if (_isTeam) {
      for (final c in widget.categories) {
        final m = c as Map;
        final slug = m['slug'];
        _counts[m['id'] as int] = slug == 'mason' ? 2 : (slug == 'helper' ? 5 : 0);
      }
    }
  }

  @override
  void dispose() {
    _address.dispose();
    _details.dispose();
    super.dispose();
  }

  List<Map> get _workerServices => (widget.worker!['categories'] as List).map((e) => e as Map).toList();

  /// Cost per day for the current selection (an estimate, the final rate is agreed with the worker).
  int get _perDay {
    if (_isTeam) {
      var sum = 0;
      for (final c in widget.categories) {
        final m = c as Map;
        sum += (_counts[m['id'] as int] ?? 0) * ((m['default_daily_rate'] ?? 0) as int);
      }
      return sum;
    }
    final svc = _workerServices[_serviceIndex];
    return (svc['daily_rate'] ?? 0) as int;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    final s = context.read<Session>();

    final items = <Map<String, dynamic>>[];
    if (_isTeam) {
      _counts.forEach((id, qty) {
        if (qty > 0) items.add({'category_id': id, 'quantity': qty});
      });
      if (items.isEmpty) {
        showError(context, ApiException(0, s.t('pick_workers')));
        return;
      }
    } else {
      items.add({'category_id': _workerServices[_serviceIndex]['id']});
    }

    setState(() => _busy = true);
    try {
      await s.api.post('/bookings', {
        'type': _isTeam ? 'team' : 'individual',
        if (!_isTeam) 'worker_id': widget.worker!['id'],
        'items': items,
        'start_date': DateFormat('yyyy-MM-dd').format(_date),
        'start_time':
            '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
        'days': _days,
        if (_address.text.trim().isNotEmpty) 'address_text': _address.text.trim(),
        if (_details.text.trim().isNotEmpty) 'description': _details.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('request_sent'))));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final total = _perDay * _days;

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
                Expanded(
                  child: Text(
                    _isTeam ? s.t('book_team') : s.t('book_worker'),
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              children: [
                if (_isTeam) _teamCard(s) else _workerCard(s),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _FieldTile(label: s.t('start_date'), value: DateFormat('EEE, d MMM').format(_date), onTap: _pickDate)),
                    const SizedBox(width: 10),
                    Expanded(child: _FieldTile(label: s.t('time'), value: _time.format(context), onTap: _pickTime)),
                  ],
                ),
                const SizedBox(height: 14),
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text(s.t('days'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                      _Stepper(value: _days, min: 1, max: 60, onChanged: (v) => setState(() => _days = v)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GlassCard(
                  child: TextField(
                    controller: _address,
                    decoration: InputDecoration(labelText: s.t('work_place'), border: InputBorder.none, prefixIcon: const Icon(Icons.place_outlined)),
                  ),
                ),
                const SizedBox(height: 14),
                GlassCard(
                  child: TextField(
                    controller: _details,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: s.t('work_details'), border: InputBorder.none),
                  ),
                ),
                const SizedBox(height: 14),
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
                      Text('${s.t('estimated_cost')} · $_days ${s.t('days_short')}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('₹${NumberFormat.decimalPattern('en_IN').format(total)}',
                          style: const TextStyle(color: AppColors.orange, fontSize: 28, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(s.t('final_rate_note'), style: const TextStyle(color: Color(0xFFC9DDD6), fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: OrangeButton(label: s.t('send_request'), icon: Icons.chevron_right_rounded, loading: _busy, onPressed: _submit),
            ),
          ),
        ],
      ),
    );
  }

  Widget _teamCard(Session s) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          for (final c in widget.categories)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  RoundIcon(icon: categoryIcon((c as Map)['slug'] as String?)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.localName(c), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('₹${c['default_daily_rate']} ${s.t('each_per_day')}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  _Stepper(
                    value: _counts[c['id'] as int] ?? 0,
                    min: 0,
                    max: 50,
                    onChanged: (v) => setState(() => _counts[c['id'] as int] = v),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _workerCard(Session s) {
    final w = widget.worker!;
    final services = _workerServices;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.green,
                child: Text(((w['name'] ?? '?') as String).characters.first.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text((w['name'] ?? '').toString(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              Text('₹${services[_serviceIndex]['daily_rate']}${s.t('per_day')}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 12),
          Text(s.t('service'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < services.length; i++)
                ChoiceChip(
                  label: Text(s.localName(services[i])),
                  selected: i == _serviceIndex,
                  onSelected: (_) => setState(() => _serviceIndex = i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FieldTile extends StatelessWidget {
  const _FieldTile({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.min, required this.max, required this.onChanged});

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(icon: Icons.remove_rounded, filled: false, onTap: value > min ? () => onChanged(value - 1) : null),
        SizedBox(width: 36, child: Center(child: Text('$value', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)))),
        _StepButton(icon: Icons.add_rounded, filled: true, onTap: value < max ? () => onChanged(value + 1) : null),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.filled, required this.onTap});

  final IconData icon;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: filled ? AppColors.green : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: filled ? null : Border.all(color: const Color(0xFFCFCBBB), width: 1.5),
          ),
          child: Icon(icon, color: filled ? Colors.white : AppColors.charcoal),
        ),
      ),
    );
  }
}
