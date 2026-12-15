import 'dart:async';
import '../../../core/widgets/jovx_member_bar.dart';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../store/presentation/product_sheet_launcher.dart';
import '../data/home_discounts_repository.dart';
import '../domain/home_offer.dart';
import 'home_discount_card.dart';
import 'home_redesign_widgets.dart';

/// Every discount, loaded a page at a time. Unfiltered it opens with the same
/// offers as Home, in Home's order, followed by the rest biggest first; one
/// category shows only its offers, biggest first.
class HomeDiscountsScreen extends StatefulWidget {
  final HomeDiscountsRepository repository;

  /// The app's controller: what a product's sheet needs to open the partner's
  /// page and to send the member's position.
  final JovxController appController;
  const HomeDiscountsScreen({
    super.key,
    required this.appController,
    this.repository = const HomeDiscountsRepository(),
  });

  @override
  State<HomeDiscountsScreen> createState() => _HomeDiscountsScreenState();
}

class _HomeDiscountsScreenState extends State<HomeDiscountsScreen> {
  /// Null means all categories.
  String? _category;

  /// Category id to name, gathered from the offers seen without a filter.
  final _categories = <String, String>{};
  final _offers = <HomeOffer>[];

  /// The offers Home leads with, so later pages do not repeat them.
  final _leading = <String>{};
  int? _next = 0;
  bool _loading = false;
  bool _failed = false;

  /// Answers for an earlier filter or refresh are dropped.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  Future<void> _reload() {
    _generation++;
    setState(() {
      _offers.clear();
      _leading.clear();
      _next = 0;
      _loading = false;
      _failed = false;
    });
    return _loadMore();
  }

  Future<void> _loadMore() async {
    final offset = _next;
    if (_loading || offset == null) return;
    final generation = _generation;
    final category = _category;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final home = category == null && offset == 0
          ? await widget.repository.top()
          : const <HomeOffer>[];
      final page = await widget.repository.all(
        categoryId: category,
        offset: offset,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _offers.addAll(home);
        _leading.addAll(home.map((offer) => offer.id));
        _offers.addAll(
          page.offers.where((offer) => !_leading.contains(offer.id)),
        );
        _next = page.nextOffset;
        if (category == null) {
          for (final offer in [...home, ...page.offers]) {
            if (offer.categoryId.isNotEmpty && offer.categoryName.isNotEmpty) {
              _categories[offer.categoryId] = offer.categoryName;
            }
          }
        }
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() => _failed = true);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _select(String? category) {
    if (category == _category) return;
    _category = category;
    unawaited(_reload());
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: const JovxMemberBar(title: 'كل الخصومات'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_categories.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Row(
                children: [
                  _chip('الكل', null),
                  for (final entry in _categories.entries)
                    _chip(entry.value, entry.key),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(onRefresh: _reload, child: _list()),
          ),
        ],
      ),
    ),
  );

  Widget _chip(String label, String? value) {
    final on = value == _category;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: on,
        showCheckmark: false,
        selectedColor: homeCardForest,
        backgroundColor: Colors.transparent,
        labelStyle: TextStyle(
          color: on ? homeCardCream : homeCardForest,
          fontSize: 13,
        ),
        shape: const StadiumBorder(),
        onSelected: (_) => _select(value),
      ),
    );
  }

  Widget _list() {
    if (_offers.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          if (_loading)
            const LinearProgressIndicator()
          else if (_failed)
            TextButton.icon(
              onPressed: _loadMore,
              icon: const Icon(Icons.refresh),
              label: const Text('تعذر تحميل العروض · إعادة المحاولة'),
            )
          else
            const Text(
              'لا توجد خصومات متاحة حالياً.',
              textAlign: TextAlign.center,
            ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final columns =
            c.maxWidth < 324 || MediaQuery.textScalerOf(context).scale(14) > 21
            ? 1
            : 2;
        final rows = (_offers.length + columns - 1) ~/ columns;
        // Built row by row, so a long list stays lazy.
        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          itemCount: rows + (_next != null ? 1 : 0),
          itemBuilder: (context, line) {
            if (line >= rows) return _footer();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < columns; column++) ...[
                    if (column > 0) const SizedBox(width: 10),
                    Expanded(
                      child: line * columns + column < _offers.length
                          ? _card(_offers[line * columns + column])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _card(HomeOffer offer) => HomeDiscountCard.offer(
    offer,
    onTap: () =>
        showProductSheet(context, offer, controller: widget.appController),
  );

  /// Reaching the end asks for the next page; after a failure the member asks.
  Widget _footer() {
    if (_failed) {
      return TextButton.icon(
        onPressed: _loadMore,
        icon: const Icon(Icons.refresh),
        label: const Text('تعذر تحميل المزيد · إعادة المحاولة'),
      );
    }
    if (!_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadMore());
      });
    }
    return const Padding(
      padding: EdgeInsets.all(12),
      child: LinearProgressIndicator(),
    );
  }
}
