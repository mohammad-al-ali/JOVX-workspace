import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_guest_gate_strings.dart';
import '../../../core/network/jovx_api.dart';
import '../data/card_repository.dart';
import 'card_screen.dart';
import '../../../core/localization/jovx_l10n.dart';

const _forest = Color(0xFF07543B);
const _ink = Color(0xFF063E2D);
const _cream = Color(0xFFFFF9EE);

/// Shows the member's card code over the current page. Returns once closed.
Future<void> showCardQrSheet(
  BuildContext context, {
  required JovxController controller,
  required VoidCallback onDetails,
  CardRepository? repository,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: _cream,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
  ),
  builder: (sheet) => Directionality(
    textDirection: jovxTextDirection,
    child: CardQrSheet(
      controller: controller,
      repository: repository,
      onDetails: () {
        Navigator.pop(sheet);
        onDetails();
      },
    ),
  ),
);

/// The card code with its countdown. A code that expires while the sheet is
/// open is replaced by a new one.
class CardQrSheet extends StatefulWidget {
  final JovxController controller;
  final CardRepository? repository;
  final VoidCallback onDetails;

  const CardQrSheet({
    super.key,
    required this.controller,
    required this.onDetails,
    this.repository,
  });

  @override
  State<CardQrSheet> createState() => _CardQrSheetState();
}

class _CardQrSheetState extends State<CardQrSheet> {
  static const _codeSize = 220.0;

  late final CardRepository _repository =
      widget.repository ??
      CardRepository(
        sessions: widget.controller.sessions,
        offlineCard: widget.controller.offlineCard,
      );
  MemberScanToken? _code;
  String _error = '';
  bool _loading = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.controller.loggedIn) unawaited(_load());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// [renewing] keeps the old code on screen: a code made on the phone is
  /// replaced at once, and a spinner every half minute would only flicker.
  Future<void> _load({bool renewing = false}) async {
    if (_loading) return;
    _ticker?.cancel();
    final owner = widget.controller.sessions.memberIdentity;
    setState(() {
      _loading = true;
      _error = '';
      if (!renewing) _code = null;
    });
    MemberScanToken? code;
    var error = '';
    try {
      code = await _repository.scanToken().timeout(const Duration(seconds: 15));
    } on JovxApiException catch (e) {
      error = memberCardError(
        e.code,
        family: widget.controller.isFamilyAccount,
      );
    } catch (_) {
      error = memberCardError('');
    }
    if (!mounted) return;
    // A code that arrives after an account switch belongs to someone else.
    if (!widget.controller.loggedIn ||
        widget.controller.sessions.memberIdentity != owner) {
      code = null;
      error = memberCardError('AUTH_REQUIRED');
    }
    if (code != null && code.expired) {
      code = null;
      error = memberCardError('');
    }
    setState(() {
      _loading = false;
      _code = code;
      _error = error;
    });
    if (code != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    if (!mounted) return;
    if (_code?.expired ?? true) {
      unawaited(_load(renewing: _code?.offline ?? false));
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = widget.controller.loggedIn;
    final code = _code;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9CFB6),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            signedIn
                ? jovxL10n.cardShowCodeToPartner
                : JovxGuestGateStrings.cardSheetSignedOut,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (signedIn) ...[
            const SizedBox(height: 14),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: SizedBox.square(
                  dimension: _codeSize,
                  child: code != null
                      ? MemberQrCode(data: code.token, size: _codeSize)
                      : Center(
                          child: _loading
                              ? const CircularProgressIndicator()
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _error,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: _ink),
                                    ),
                                    TextButton(
                                      onPressed: () => unawaited(_load()),
                                      child: Text(jovxL10n.commonRetry),
                                    ),
                                  ],
                                ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              code == null ? '' : jovxL10n.cardCodeRenewsIn(code.remainingSeconds()),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _forest, fontSize: 13),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              key: const Key('card-sheet-details'),
              onPressed: widget.onDetails,
              style: OutlinedButton.styleFrom(
                foregroundColor: _forest,
                side: const BorderSide(color: _forest),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.badge_outlined, size: 19),
              label: Text(jovxL10n.cardDetails),
            ),
          ],
        ],
      ),
    );
  }
}
