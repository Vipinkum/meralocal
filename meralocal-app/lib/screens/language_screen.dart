import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/session.dart';
import '../core/strings.dart';
import '../core/theme.dart';

/// Language picker. Shown on first launch and again from Profile.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key, this.firstRun = false});

  final bool firstRun;

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = context.read<Session>().language;
  }

  Future<void> _done() async {
    final session = context.read<Session>();
    final nav = Navigator.of(context);
    await session.setLanguage(_selected);
    if (!widget.firstRun && nav.canPop()) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Preview the screen text in the language that is currently highlighted.
    String t(String key) => tr(_selected, key);

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (!widget.firstRun)
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        tooltip: 'Back',
                      ),
                    const Icon(Icons.language_rounded, color: AppColors.orange, size: 26),
                    const SizedBox(width: 8),
                    Text(t('app_name'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 16),
                Text(t('choose_language'),
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.25)),
                const SizedBox(height: 6),
                const Text('Choose your language', style: TextStyle(color: Color(0xFFC9DDD6), fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              children: [
                for (final lang in kLanguages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LanguageTile(
                      lang: lang,
                      selected: lang.code == _selected,
                      onTap: () => setState(() => _selected = lang.code),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(t('language_note'),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted, height: 1.4)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: OrangeButton(label: t('continue'), icon: Icons.chevron_right_rounded, onPressed: _done),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({required this.lang, required this.selected, required this.onTap});

  final Language lang;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      radius: 18,
      borderColor: selected ? AppColors.orange : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          RoundIcon(icon: Icons.translate_rounded, bg: selected ? AppColors.sand : AppColors.mint, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lang.native, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                Text(lang.english, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
              ],
            ),
          ),
          selected
              ? Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, size: 16, color: AppColors.charcoal),
                )
              : Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFB9B5A4), width: 2)),
                ),
        ],
      ),
    );
  }
}
