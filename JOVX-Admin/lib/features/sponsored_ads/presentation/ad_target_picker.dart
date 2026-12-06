import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/sponsored_ads_admin.dart';
import 'sponsored_ad_texts.dart';

/// A searchable list of partners or products; pops the chosen one.
class AdTargetPicker extends StatefulWidget {
  final String title;
  final Future<List<AdTargetOption>> Function(String query) search;
  const AdTargetPicker({super.key, required this.title, required this.search});

  @override
  State<AdTargetPicker> createState() => _AdTargetPickerState();
}

class _AdTargetPickerState extends State<AdTargetPicker> {
  List<AdTargetOption> options = const [];
  bool loading = true;
  String? error;
  Timer? debounce;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final ticket = ++_asked;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final answer = await widget.search(query);
      if (!mounted || ticket != _asked) return;
      setState(() => options = answer);
    } on AdAdminException catch (failure) {
      if (mounted && ticket == _asked) {
        setState(() => error = adFailureText(failure.failure));
      }
    } catch (_) {
      if (mounted && ticket == _asked) {
        setState(() => error = adFailureText(AdAdminFailure.unknown));
      }
    } finally {
      if (mounted && ticket == _asked) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            key: const Key('ad-target-search'),
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'ابحث بالاسم',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (text) {
              debounce?.cancel();
              debounce = Timer(
                const Duration(milliseconds: 350),
                () => _search(text),
              );
            },
          ),
        ),
        if (loading) const LinearProgressIndicator(),
        if (error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(error!, style: const TextStyle(color: AdminPalette.warning)),
          ),
        Expanded(
          child: ListView(
            children: [
              if (!loading && error == null && options.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'لا نتائج.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AdminPalette.muted),
                  ),
                ),
              for (final option in options)
                ListTile(
                  key: ValueKey('ad-target-${option.id}'),
                  title: Text(option.name),
                  subtitle: option.detail.isEmpty ? null : Text(option.detail),
                  onTap: () => Navigator.of(context).pop(option),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
