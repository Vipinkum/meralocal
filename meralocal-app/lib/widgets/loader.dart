import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/session.dart';
import '../core/theme.dart';

/// Runs [load], shows a spinner, an error with a retry button, or the result.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, VoidCallback reload) builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  void _reload() {
    setState(() => _future = widget.load());
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<Session>();

    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: AppColors.green));
        }
        if (snap.hasError) {
          final message = snap.error is Exception ? snap.error.toString() : s.t('error_generic');
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _reload, child: Text(s.t('retry'))),
                ],
              ),
            ),
          );
        }
        return widget.builder(context, snap.data as T, _reload);
      },
    );
  }
}

void showError(BuildContext context, Object error) {
  final s = context.read<Session>();
  final text = error is Exception ? error.toString() : s.t('error_generic');
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
