import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/session.dart';
import '../core/theme.dart';
import 'language_screen.dart';

/// Phone number + OTP sign-in. New users also pick Customer or Worker.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  String _role = 'customer';
  bool _otpSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = context.read<Session>().t('error_generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final t = s.t;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            GradientHeader(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LanguageScreen())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0x26FFFFFF),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0x3DFFFFFF)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.language_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text('हिं / EN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(t('app_name'), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(t('tagline'), style: const TextStyle(color: Color(0xFFC9DDD6), fontSize: 15, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _phone,
                      enabled: !_otpSent,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                      decoration: InputDecoration(labelText: t('phone'), prefixText: '+91  ', border: const OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    if (!_otpSent) ...[
                      Text(t('i_am'), style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: _RoleChoice(label: t('customer'), selected: _role == 'customer', onTap: () => setState(() => _role = 'customer'))),
                          const SizedBox(width: 10),
                          Expanded(child: _RoleChoice(label: t('worker'), selected: _role == 'worker', onTap: () => setState(() => _role = 'worker'))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(labelText: t('your_name'), border: const OutlineInputBorder()),
                      ),
                    ] else ...[
                      TextField(
                        controller: _otp,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                        decoration: InputDecoration(labelText: t('enter_otp'), border: const OutlineInputBorder()),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Color(0xFF9B1C1C), fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 18),
                    OrangeButton(
                      label: _otpSent ? t('verify') : t('send_otp'),
                      loading: _busy,
                      onPressed: () {
                        if (!_otpSent) {
                          _run(() async {
                            await s.requestOtp(_phone.text.trim());
                            if (mounted) setState(() => _otpSent = true);
                          });
                        } else {
                          _run(() => s.verifyOtp(
                                phone: _phone.text.trim(),
                                code: _otp.text.trim(),
                                role: _role,
                                name: _name.text,
                              ));
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleChoice extends StatelessWidget {
  const _RoleChoice({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      radius: 14,
      borderColor: selected ? AppColors.orange : null,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(child: Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: selected ? AppColors.green : AppColors.muted))),
    );
  }
}
