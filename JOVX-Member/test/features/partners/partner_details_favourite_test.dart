import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart'
    show JovxApiException;
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_favourites_repository.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../partner_ratings/fake_partner_ratings_repository.dart';

class _Hearts implements PartnerFavouritesRepository {
  _Hearts(this.marked);
  final Set<String> marked;
  final sets = <(String, bool)>[];
  int reads = 0;
  Object? failWith;

  @override
  Future<Set<String>> ids() async {
    reads++;
    return {...marked};
  }

  @override
  Future<void> set(String partnerId, {required bool favourite}) async {
    sets.add((partnerId, favourite));
    final error = failWith;
    if (error != null) throw error;
    favourite ? marked.add(partnerId) : marked.remove(partnerId);
  }
}

class _Controller extends JovxController {
  _Controller(PartnerFavouritesRepository hearts, {required this.signedIn})
    : super(partnerFavouritesRepo: hearts);

  final bool signedIn;

  @override
  bool get loggedIn => signedIn;

  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<void> refreshMember() async {}
}

PartnerSummary _partner() => PartnerSummary(
  id: 'legacy-1',
  slug: 'p1',
  name: 'ناصيف',
  category: 'التسوق',
  discount: 15,
  imageUrl: '',
  description: '',
  location: 'الحسكة',
  featured: false,
  phone: '0933000000',
  branches: [
    PartnerBranch(
      id: 'b1',
      name: 'الفرع الرئيسي',
      city: 'الحسكة',
      address: 'مقابل جوفكس',
      latitude: 36.5,
      longitude: 40.7,
    ),
  ],
);

Future<_Controller> _pump(
  WidgetTester tester,
  _Hearts hearts, {
  bool signedIn = true,
  String? springPartnerId = 'spring-1',
}) async {
  SharedPreferences.setMockInitialValues({});
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    channel,
    (_) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = _Controller(hearts, signedIn: signedIn);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: PartnerDetailsScreen(
          controller: controller,
          partner: _partner(),
          springPartnerId: springPartnerId,
          ratingsRepository: FakePartnerRatingsRepository(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return controller;
}

const _add = 'إضافة إلى المفضلة';
const _remove = 'إزالة من المفضلة';

void main() {
  testWidgets('the heart shows what the account marked, by the Spring id', (
    tester,
  ) async {
    final hearts = _Hearts({'spring-1'});
    await _pump(tester, hearts);
    expect(find.byTooltip(_remove), findsOneWidget);
    expect(find.byTooltip(_add), findsNothing);
    expect(hearts.reads, 1);
  });

  testWidgets('a tap goes through the controller, and a second one removes', (
    tester,
  ) async {
    final hearts = _Hearts({});
    final app = await _pump(tester, hearts);
    await tester.tap(find.byTooltip(_add));
    await tester.pump();
    expect(find.byTooltip(_remove), findsOneWidget);
    await tester.pump();
    expect(hearts.sets, [('spring-1', true)]);
    expect(app.partnerFavourites.isFavourite('spring-1'), isTrue);

    await tester.tap(find.byTooltip(_remove));
    await tester.pump();
    await tester.pump();
    expect(hearts.sets.last, ('spring-1', false));
    expect(find.byTooltip(_add), findsOneWidget);
  });

  testWidgets('a refusal turns the heart back and says so', (tester) async {
    final hearts = _Hearts({})..failWith = JovxApiException('HTTP_500');
    await _pump(tester, hearts);
    await tester.tap(find.byTooltip(_add));
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip(_add), findsOneWidget);
    expect(find.text('تعذر تحديث المفضلة. حاول مرة ثانية.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('a partner that is gone says so', (tester) async {
    final hearts = _Hearts({})
      ..failWith = JovxApiException('PARTNER_NOT_FOUND', status: 404);
    await _pump(tester, hearts);
    await tester.tap(find.byTooltip(_add));
    await tester.pump();
    await tester.pump();
    expect(find.text('هذا الشريك لم يعد متاحًا.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('a guest sees the heart; pressing it asks to sign in and sends '
      'nothing', (tester) async {
    final hearts = _Hearts({'spring-1'});
    await _pump(tester, hearts, signedIn: false);
    expect(find.byTooltip(_add), findsOneWidget);
    await tester.tap(find.byTooltip(_add));
    await tester.pump();
    expect(find.text('المفضلة متاحة بعد تسجيل الدخول كعضو.'), findsNothing);
    expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
    expect(find.text(JovxGuestGateStrings.signIn), findsOneWidget);
    expect(hearts.reads, 0);
    expect(hearts.sets, isEmpty);
  });

  testWidgets('a page opened without the Spring partner has no heart', (
    tester,
  ) async {
    final hearts = _Hearts({'spring-1'});
    await _pump(tester, hearts, springPartnerId: null);
    expect(find.byTooltip(_add), findsNothing);
    expect(find.byTooltip(_remove), findsNothing);
    expect(hearts.sets, isEmpty);
  });

  testWidgets('the visit statistics are gone from the page', (tester) async {
    await _pump(tester, _Hearts({}));
    expect(find.text('قيمة عضويتك'), findsNothing);
    expect(find.textContaining('آخر عملية'), findsNothing);
    expect(find.textContaining('وفّرت'), findsNothing);
    expect(
      find.text('قدّم عضويتك عند الدفع وابدأ أول توفيرك هنا.'),
      findsNothing,
    );
  });
}
