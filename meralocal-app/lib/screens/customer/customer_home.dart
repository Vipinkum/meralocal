import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import 'book_screen.dart';

class _HomeData {
  _HomeData(this.categories, this.workers);

  final List<dynamic> categories;
  final List<dynamic> workers;
}

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int? _categoryId;
  String _query = '';
  late Future<_HomeData> _future;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_HomeData> _fetch() async {
    final api = context.read<Session>().api;
    final categories = await api.get('/categories');
    final workers = await api.get('/workers', query: {
      if (_categoryId != null) 'category_id': '$_categoryId',
      if (_query.isNotEmpty) 'q': _query,
    });
    return _HomeData(categories['data'] as List<dynamic>, workers['data'] as List<dynamic>);
  }

  void _refresh() => setState(() => _future = _fetch());

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final name = (s.user?['name'] ?? '').toString();

    return Column(
      children: [
        GradientHeader(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('namaste'), style: const TextStyle(color: Color(0xFFC9DDD6), fontSize: 14, fontWeight: FontWeight.w600)),
              Text(name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Text(s.t('what_work_today'),
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 6),
              Text(s.t('find_workers'), style: const TextStyle(color: Color(0xFFC9DDD6), fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  _query = v.trim();
                  _refresh();
                },
                decoration: InputDecoration(
                  hintText: s.t('search_hint'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: const Color(0xEBFFFFFF),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<_HomeData>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: AppColors.green));
              }
              if (snap.hasError) {
                final msg = snap.error is Exception ? snap.error.toString() : s.t('error_generic');
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(msg, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: _refresh, child: Text(s.t('retry'))),
                    ],
                  ),
                );
              }
              final data = snap.data!;
              return RefreshIndicator(
                onRefresh: () async => _refresh(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  children: [
                    Text(s.t('who_needed'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.95,
                      children: [
                        for (final c in data.categories)
                          _CategoryTile(
                            label: s.localName(c as Map),
                            icon: categoryIcon(c['slug'] as String?),
                            selected: _categoryId == c['id'],
                            onTap: () {
                              _categoryId = _categoryId == c['id'] ? null : c['id'] as int;
                              _refresh();
                            },
                          ),
                        _CategoryTile(
                          label: s.t('labour_team'),
                          icon: Icons.groups_rounded,
                          highlight: true,
                          onTap: () => _openBook(context, data.categories, null),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _TeamPromo(onTap: () => _openBook(context, data.categories, null)),
                    const SizedBox(height: 22),
                    Text(s.t('nearby_workers'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    if (data.workers.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(child: Text(s.t('nothing_here'), style: const TextStyle(color: AppColors.muted))),
                      ),
                    for (final w in data.workers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _WorkerCard(worker: w as Map, onTap: () => _openBook(context, data.categories, w)),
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

  void _openBook(BuildContext context, List<dynamic> categories, Map? worker) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookScreen(categories: categories, worker: worker)));
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.label, required this.icon, required this.onTap, this.selected = false, this.highlight = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      radius: 18,
      borderColor: (selected || highlight) ? AppColors.orange : null,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          RoundIcon(icon: icon, bg: (selected || highlight) ? AppColors.sand : AppColors.mint),
          const SizedBox(height: 8),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _TeamPromo extends StatelessWidget {
  const _TeamPromo({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFFF9BE6D), Color(0xFFF2A03A)]),
        boxShadow: const [BoxShadow(color: Color(0x47F4A340), blurRadius: 22, offset: Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.t('need_team'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(s.t('need_team_sub'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.green,
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(s.t('book_team'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({required this.worker, required this.onTap});

  final Map worker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final name = (worker['name'] ?? '').toString();
    final cats = (worker['categories'] as List).map((c) => s.localName(c as Map)).join(', ');
    final rating = (worker['rating_avg'] ?? 0).toString();
    final count = worker['rating_count'] ?? 0;
    final available = worker['available'] == true || worker['is_available'] == true;

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.green,
            child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text('$cats · ${worker['experience_years'] ?? 0} yrs',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 16, color: AppColors.orange),
                    const SizedBox(width: 4),
                    Text('$rating ($count)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (available) StatusChip(label: s.t('available')),
              const SizedBox(height: 8),
              Text('₹${worker['daily_rate'] ?? 0}${s.t('per_day')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }
}
