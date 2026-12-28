import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../../core/platform/admin_media_picker.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_numbers.dart';
import '../../../widgets/admin_form_widgets.dart';
import '../domain/sponsored_ads_admin.dart';
import 'ad_campaign_editor_controller.dart';
import 'ad_image_section.dart';
import 'ad_image_strings.dart';
import 'ad_image_upload.dart';
import 'ad_places_card.dart';
import 'ad_target_picker.dart';
import 'sponsored_ad_texts.dart';

/// One campaign: its picture, texts, places, destination and dates, with
/// pause, resume and archive for an existing one. Pops true after a change.
class AdCampaignEditorScreen extends StatefulWidget {
  final SponsoredAdsAdminRepository repository;
  final AdCampaign? campaign;
  final DateTime Function()? clock;
  final Future<String?> Function()? pickImage;

  /// Crops a picked file to the ad ratio and returns the cropped file's path,
  /// or null when cancelled; tests pass a fake.
  final Future<String?> Function(BuildContext context, String sourcePath)?
  cropImage;

  const AdCampaignEditorScreen({
    super.key,
    required this.repository,
    this.campaign,
    this.clock,
    this.pickImage,
    this.cropImage,
  });

  @override
  State<AdCampaignEditorScreen> createState() => _AdCampaignEditorScreenState();
}

class _AdCampaignEditorScreenState extends State<AdCampaignEditorScreen> {
  late final c = AdCampaignEditorController(
    widget.repository,
    campaign: widget.campaign,
    clock: widget.clock,
  )..loadStats();
  bool changed = false;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  /// Pick, crop to the ad ratio, preview and confirm; the confirmed picture is
  /// uploaded on save. [source] cuts an already picked file again.
  Future<void> _pickImage({String? source}) async {
    final ConfirmedImage? image;
    try {
      image = await pickImageWithPreview(
        context,
        pick: widget.pickImage ?? AdminMediaPicker.pickImage,
        spec: adCampaignImage(cropStep: widget.cropImage),
        confirmLabel: ImageUploadStrings.use,
        source: source,
      );
    } on PlatformException catch (error) {
      c.update(
        () => c.error = error.code == 'PICKER_BUSY'
            ? AdImageStrings.pickerBusy
            : AdImageStrings.pickerUnavailable,
      );
      return;
    } catch (_) {
      c.update(() => c.error = AdImageStrings.pickerUnavailable);
      return;
    }
    if (image == null || !mounted) return;
    await c.attachImage(image.value, source: image.source);
  }

  Future<void> _pickTarget() async {
    final product = c.target == AdTarget.product;
    final option = await Navigator.of(context).push<AdTargetOption>(
      MaterialPageRoute(
        builder: (_) => AdTargetPicker(
          title: product ? 'اختر المنتج' : 'اختر الشريك',
          search: product ? c.repository.searchProducts : c.repository.searchPartners,
        ),
      ),
    );
    if (option != null) {
      c.update(() {
        c.targetId = option.id;
        c.targetName = option.name;
      });
    }
  }

  Future<void> _pickDay({required bool start}) async {
    final today = c.today;
    final first = start
        ? (c.startDay.isBefore(today) ? c.startDay : today)
        : (c.startDay.isAfter(today) ? c.startDay : today);
    final last = start
        ? today.add(const Duration(days: 366))
        : c.startDay.add(const Duration(days: 365));
    var initial = start ? c.startDay : c.endDay;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: start ? 'أول يوم للإعلان' : 'آخر يوم للإعلان',
    );
    if (day == null) return;
    if (start) {
      c.chooseStart(day);
    } else {
      c.update(() => c.endDay = day);
    }
  }

  Future<void> _save() async {
    final saved = await c.save();
    // A create may succeed while its image upload fails: the list must reload.
    if (c.campaign != null) changed = true;
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _setState(AdCampaignState state) async {
    if (state == AdCampaignState.archived) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('أرشفة الحملة؟'),
          content: const Text('يختفي الإعلان نهائياً ولا يمكن إعادته.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('أرشفة'),
            ),
          ],
        ),
      );
      if (sure != true) return;
    }
    if (await c.setState(state) && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) Navigator.of(context).pop(changed);
    },
    child: ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(c.isNew ? 'حملة جديدة' : 'الحملة')),
        body: AbsorbPointer(
          absorbing: c.busy || c.readOnly,
          child: ListView(
            padding: const EdgeInsets.all(AdminSpace.md),
            children: [
              if (c.readOnly)
                const _Note('هذه الحملة مؤرشفة. تُعرض للاطلاع فقط.'),
              if (c.stats != null) _Note('${adStatsText(c.stats!)} في آخر 30 يوماً'),
              AdminFormCard(
                title: AdImageStrings.previewTitle,
                children: [
                  AdImageSection(
                    controller: c,
                    onPick: _pickImage,
                    onRecrop: () => _pickImage(source: c.imageSource),
                  ),
                ],
              ),
              AdminFormCard(
                title: AdImageStrings.cardText,
                children: [
                  TextFormField(
                    key: const Key('ad-title'),
                    initialValue: c.title,
                    maxLength: 80,
                    decoration: const InputDecoration(labelText: 'العنوان'),
                    onChanged: (v) => c.update(() => c.title = v),
                  ),
                  TextFormField(
                    key: const Key('ad-subtitle'),
                    initialValue: c.subtitle,
                    maxLength: 160,
                    decoration: const InputDecoration(
                      labelText: 'سطر ثانٍ (اختياري)',
                    ),
                    onChanged: (v) => c.update(() => c.subtitle = v),
                  ),
                ],
              ),
              AdminFormCard(
                title: AdImageStrings.cardPlaces,
                children: [
                  for (final place in AdPlace.values)
                    CheckboxListTile(
                      key: ValueKey('ad-place-${place.wire}'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      secondary: Icon(
                        AdPlacesCard.iconOf(place),
                        color: AdminPalette.forest,
                      ),
                      title: Text(place.label),
                      value: c.places.contains(place),
                      onChanged: (on) => c.update(
                        () => on ?? false
                            ? c.places.add(place)
                            : c.places.remove(place),
                      ),
                    ),
                ],
              ),
              AdminFormCard(
                title: AdImageStrings.cardTarget,
                children: [
                  Wrap(
                    spacing: AdminSpace.xs,
                    children: [
                      for (final target in AdTarget.values)
                        ChoiceChip(
                          key: ValueKey('ad-target-type-${target.wire}'),
                          label: Text(target.label),
                          selected: c.target == target,
                          onSelected: (_) => c.chooseTarget(target),
                        ),
                    ],
                  ),
                  if (c.target != AdTarget.none)
                    ListTile(
                      key: const Key('ad-target-choose'),
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        c.target == AdTarget.partner
                            ? Icons.storefront_outlined
                            : Icons.shopping_bag_outlined,
                      ),
                      title: Text(
                        c.targetName.isNotEmpty
                            ? c.targetName
                            : c.targetId.isNotEmpty
                            ? 'الاختيار المحفوظ'
                            : (c.target == AdTarget.partner
                                  ? 'اختر الشريك'
                                  : 'اختر المنتج'),
                      ),
                      // «تغيير» only once there is something to change.
                      trailing: c.targetId.isEmpty && c.targetName.isEmpty
                          ? const Icon(Icons.chevron_right_rounded)
                          : const Text('تغيير'),
                      onTap: _pickTarget,
                    ),
                ],
              ),
              AdminFormCard(
                title: AdImageStrings.cardPeriod,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('ad-start'),
                          onPressed: () => _pickDay(start: true),
                          child: Text('من ${adDayText(c.startDay)}'),
                        ),
                      ),
                      const SizedBox(width: AdminSpace.xs),
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('ad-end'),
                          onPressed: () => _pickDay(start: false),
                          child: Text('إلى ${adDayText(c.endDay)}'),
                        ),
                      ),
                    ],
                  ),
                  ExpansionTile(
                    key: const Key('ad-advanced'),
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(top: AdminSpace.xs),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: const Text(AdImageStrings.advanced),
                    children: [
                      TextFormField(
                        key: const Key('ad-priority'),
                        initialValue: '${c.priority}',
                        keyboardType: TextInputType.number,
                        inputFormatters: const [AdminDigitsInputFormatter()],
                        maxLength: 3,
                        decoration: const InputDecoration(
                          labelText: 'الأولوية',
                          helperText: 'من 1 إلى 100، الأعلى يظهر أولاً',
                          // A character count says nothing about a number from 1 to 100.
                          counterText: '',
                        ),
                        onChanged: (v) => c.update(
                          () => c.priority = int.tryParse(v) ?? 0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (!c.isNew && !c.readOnly)
                Row(
                  children: [
                    Expanded(
                      child: c.campaign!.state == AdCampaignState.paused
                          ? OutlinedButton(
                              key: const Key('ad-resume'),
                              onPressed: () => _setState(AdCampaignState.active),
                              child: const Text('استئناف'),
                            )
                          : OutlinedButton(
                              key: const Key('ad-pause'),
                              onPressed: () => _setState(AdCampaignState.paused),
                              child: const Text('إيقاف مؤقت'),
                            ),
                    ),
                    const SizedBox(width: AdminSpace.xs),
                    Expanded(
                      child: TextButton(
                        key: const Key('ad-archive'),
                        onPressed: () => _setState(AdCampaignState.archived),
                        child: const Text('أرشفة'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        bottomNavigationBar: c.readOnly && c.error == null
            ? null
            : AdminPinnedBar(
                children: [
                  if (c.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AdminSpace.xs),
                      child: Text(
                        c.error!,
                        key: const Key('ad-error'),
                        style: const TextStyle(color: AdminPalette.warning),
                      ),
                    ),
                  if (!c.readOnly)
                    FilledButton(
                      key: const Key('ad-save'),
                      onPressed: c.busy ? null : _save,
                      child: c.busy
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: AdminSpace.xs),
                                Text(
                                  c.savingCampaign
                                      ? AdImageStrings.savingCampaign
                                      : AdImageStrings.uploading(
                                          ((c.uploadProgress ?? 0) * 100)
                                              .round(),
                                        ),
                                ),
                              ],
                            )
                          : const Text('حفظ'),
                    ),
                ],
              ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: AdminSpace.sm),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AdminPalette.greenSoft,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(text),
  );
}
