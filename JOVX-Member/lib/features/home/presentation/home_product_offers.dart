import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';
import '../../store/domain/store_models.dart';
import '../../store/presentation/store_controller.dart';
import '../../store/presentation/store_member_gate.dart';
import '../../store/presentation/store_product_screen.dart';
import '../../store/presentation/store_widgets.dart';
import 'home_product_rankings.dart';
import 'home_redesign_widgets.dart';
import 'home_v3_widgets.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class HomeProductOffers extends StatelessWidget {
  const HomeProductOffers({super.key, required this.store});
  final JovxStoreController store;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final viewed = homeMostViewed(store.products, views: store.viewCountFor);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (store.loadingCatalog && store.products.isEmpty)
            const Padding(
              padding: EdgeInsets.all(JovxSpacing.md),
              child: LinearProgressIndicator(),
            ),
          if (store.catalogError.isNotEmpty)
            TextButton.icon(
              onPressed: () => store.loadCatalog(force: true),
              icon: const Icon(Icons.refresh),
              label: const Text('تعذر تحديث المنتجات · إعادة المحاولة'),
            ),
          _mostViewed(context, 'الأكثر مشاهدة', viewed),
        ],
      );
    },
  );

  Widget _mostViewed(
    BuildContext context,
    String title,
    List<StoreProduct> rows,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 22),
      HomeV3SectionTitle(title: title, icon: Icons.visibility_outlined),
      const SizedBox(height: 12),
      if (rows.isEmpty && !store.loadingCatalog && store.catalogError.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('ستظهر هنا المنتجات عند تسجيل مشاهدات لها.'),
        ),
      LayoutBuilder(
        builder: (context, c) {
          final single =
              c.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(14) > 21;
          final width = single ? c.maxWidth : (c.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 14,
            children: [
              for (final product in rows)
                SizedBox(width: width, child: _card(context, product)),
            ],
          );
        },
      ),
    ],
  );
  Widget _card(BuildContext context, StoreProduct p) => Material(
    color: homeCardCream,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    elevation: 1.5,
    shadowColor: const Color(0x332D2414),
    child: InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => StoreProductScreen(
            store: store,
            productCode: p.id,
            onRequireLogin: () => requireStoreMemberLogin(context, store.app),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 1.12,
                child: StoreProductImage(product: p, fit: BoxFit.cover),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xB9002018),
                    borderRadius: BorderRadius.circular(JovxRadii.sm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.visibility_outlined,
                        color: Colors.white,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${store.viewCountFor(p)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(JovxSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.seller,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: JovxColors.gray, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  p.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: homeCardForest,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 10),
                if (p.discountPercent > 0)
                  Text(
                    storeMoney(p.price),
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: JovxColors.gray,
                      fontSize: 12,
                    ),
                  ),
                Text(
                  storeMoney(p.memberPrice ?? p.price),
                  style: const TextStyle(
                    color: homeCardForest,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE8AC),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.stars_rounded,
                        size: 17,
                        color: Color(0xFFA56F34),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${p.rewardPoints} نقطة',
                          style: const TextStyle(
                            color: homeCardForest,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
