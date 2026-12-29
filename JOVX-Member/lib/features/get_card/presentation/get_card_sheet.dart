import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/localization/jovx_get_card_strings.dart';
import '../../../core/localization/jovx_guest_gate_strings.dart';
import '../../../core/widgets/jovx_gate_sheet.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/spring_card_contact_repository.dart';
import '../domain/get_card_contact.dart';

/// Opens a link outside the app; true when something took it.
typedef OpenWhatsApp = Future<bool> Function(Uri link);

/// What «امسح واربح» and the bar's «شاهد واربح» open for a visitor and for a
/// family member (owner decisions 2026-12-19): the gate sheet with one button,
/// «احصل على البطاقة», which opens WhatsApp to the staff with the question
/// typed. [family] picks the title, the sentence and the message; [feature] is
/// the name of what was tapped, said to a visitor. A points store product opens
/// the same sheet with its own [buttonLabel], «احصل عليه».
Future<void> showGetCardSheet(
  BuildContext context, {
  required bool family,
  required String feature,
  String? buttonLabel,
  CardContactRepository? repository,
  OpenWhatsApp? openWhatsApp,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final direction = Directionality.maybeOf(context);
  return showJovxGateSheet(
    context,
    title: family
        ? JovxFamilyStrings.holderOnlyTitle
        : JovxGuestGateStrings.sheetTitle,
    body: family
        ? JovxGetCardStrings.familyBody
        : JovxGetCardStrings.visitorBody(feature),
    actions: [
      JovxGateAction(
        key: const Key('get-card-whatsapp'),
        label: buttonLabel ?? JovxGetCardStrings.button,
        whatsapp: true,
        onPressed: (sheetContext) async {
          Navigator.of(sheetContext).pop();
          final opened = await openGetCardWhatsApp(
            family: family,
            repository: repository ?? SpringCardContactRepository(),
            openWhatsApp: openWhatsApp,
          );
          if (!opened && overlay != null && overlay.mounted) {
            showJovxMessage(
              overlay,
              JovxGetCardStrings.unavailable,
              textDirection: direction,
            );
          }
        },
      ),
    ],
  );
}

/// Reads the staff number and opens WhatsApp with the question. False when
/// there is no number, the request failed or nothing opened the link.
Future<bool> openGetCardWhatsApp({
  required bool family,
  required CardContactRepository repository,
  OpenWhatsApp? openWhatsApp,
}) async {
  try {
    final phone = await repository.whatsappPhone();
    final link = phone == null
        ? null
        : GetCardWhatsApp.link(phone, family: family);
    if (link == null) return false;
    return await (openWhatsApp ??
        (uri) => launchUrl(uri, mode: LaunchMode.externalApplication))(link);
  } catch (_) {
    return false;
  }
}
