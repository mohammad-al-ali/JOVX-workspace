import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';

import '../data/legal_document_repository.dart';
import '../../../core/localization/jovx_l10n.dart';

/// The privacy policy or the terms, as published on the server. The copy bundled
/// with the app is shown when the server does not answer.
class LegalDocumentScreen extends StatefulWidget {
  final bool privacy;

  /// Injected by tests.
  final LegalDocumentRepository? repository;

  const LegalDocumentScreen({super.key, required this.privacy, this.repository});

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  late final Future<String> text = _load();

  Future<String> _load() async {
    final published = await (widget.repository ?? ApiLegalDocumentRepository())
        .read(widget.privacy ? 'privacy' : 'terms');
    return published ?? (widget.privacy ? _privacy : _terms);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: JovxMemberBar(
          title: widget.privacy ? jovxL10n.legalPrivacyPolicy : jovxL10n.legalTerms,
        ),
        body: FutureBuilder<String>(
          future: text,
          builder: (context, snapshot) {
            final body = snapshot.data;
            if (body == null) return const Center(child: CircularProgressIndicator());
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Directionality(
                textDirection: jovxTextDirection,
                child: SelectableText(body, style: const TextStyle(fontSize: 15, height: 1.8)),
              ),
            );
          },
        ),
      );
}
String get _privacy => jovxL10n.legalPrivacyBody;
String get _terms => jovxL10n.legalTermsBody;

