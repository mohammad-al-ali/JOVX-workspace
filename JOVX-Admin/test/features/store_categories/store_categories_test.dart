import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_image_upload/testing.dart';
import 'package:jovx_admin_flutter/features/store_categories/data/api_store_category_repository.dart';
import 'package:jovx_admin_flutter/features/store_categories/domain/store_categories.dart';
import 'package:jovx_admin_flutter/features/store_categories/presentation/store_categories_controller.dart';
import 'package:jovx_admin_flutter/features/store_categories/presentation/store_categories_screen.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Map<String, Object?> _view(
  String id,
  String name, {
  String? icon,
  bool hidden = false,
  int stores = 0,
  int listed = 0,
  int order = 10,
}) => {
  'id': id,
  'name': name,
  'iconUrl': ?icon,
  'sortOrder': order,
  'hidden': hidden,
  'storeCount': stores,
  'listedStoreCount': listed,
};

/// In memory, like the server: ids are names here.
class _Categories implements StoreCategoryRepository {
  _Categories(this.rows);
  List<AdminStoreCategory> rows;
  final calls = <String>[];
  StoreCategoryFailure? refuse;

  /// When set, a creation fails once after the server saved it (a lost answer).
  bool loseNextAnswer = false;
  final created = <String, AdminStoreCategory>{};

  Never _refuse() {
    final reason = refuse!;
    refuse = null;
    throw StoreCategoryException(reason);
  }

  AdminStoreCategory _find(String id) => rows.firstWhere((c) => c.id == id);

  AdminStoreCategory _with(
    AdminStoreCategory c, {
    String? name,
    bool? hidden,
    String? icon,
  }) => AdminStoreCategory(
    id: c.id,
    name: name ?? c.name,
    iconUrl: icon ?? c.iconUrl,
    hidden: hidden ?? c.hidden,
    storeCount: c.storeCount,
    listedStoreCount: c.listedStoreCount,
  );

  void _put(AdminStoreCategory updated) =>
      rows = [for (final c in rows) c.id == updated.id ? updated : c];

  @override
  Future<List<AdminStoreCategory>> categories() async {
    calls.add('list');
    return rows;
  }

  @override
  Future<AdminStoreCategory> create(String name, {required String requestId}) async {
    calls.add('create $name $requestId');
    if (refuse != null) _refuse();
    final category = created.putIfAbsent(
      requestId,
      () => AdminStoreCategory(id: name, name: name),
    );
    if (!rows.contains(category)) rows = [...rows, category];
    if (loseNextAnswer) {
      loseNextAnswer = false;
      throw const StoreCategoryException(StoreCategoryFailure.network);
    }
    return category;
  }

  @override
  Future<AdminStoreCategory> rename(String id, String name) async {
    calls.add('rename $id $name');
    if (refuse != null) _refuse();
    final updated = _with(_find(id), name: name);
    _put(updated);
    return updated;
  }

  @override
  Future<AdminStoreCategory> setHidden(String id, bool hidden) async {
    calls.add('hidden $id $hidden');
    if (refuse != null) _refuse();
    final updated = _with(_find(id), hidden: hidden);
    _put(updated);
    return updated;
  }

  @override
  Future<AdminStoreCategory> uploadIcon(String id, String filePath) async {
    calls.add('icon $id $filePath');
    if (refuse != null) _refuse();
    final updated = _with(_find(id), icon: 'http://test/$filePath');
    _put(updated);
    return updated;
  }

  @override
  Future<List<AdminStoreCategory>> reorder(List<String> ids) async {
    calls.add('order ${ids.join(',')}');
    if (refuse != null) _refuse();
    rows = [for (final id in ids) _find(id)];
    return rows;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete $id');
    if (refuse != null) _refuse();
    rows = [for (final c in rows) if (c.id != id) c];
  }
}

const _food = AdminStoreCategory(id: 'food', name: 'مطاعم', storeCount: 12, listedStoreCount: 10);
const _clothes = AdminStoreCategory(id: 'clothes', name: 'لباس', storeCount: 2, listedStoreCount: 2);
const _empty = AdminStoreCategory(id: 'empty', name: 'ورود', hidden: true);

void main() {
  group('repository', () {
    late _Server server;
    late ApiStoreCategoryRepository repository;

    void serve(ResponseBody Function(RequestOptions) respond) {
      server = _Server(respond);
      final dio = createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
        ..httpClientAdapter = server;
      repository = ApiStoreCategoryRepository(JovxApi(dio), baseUrl: 'http://api');
    }

    test('reads every category and completes the icon address', () async {
      serve(
        (_) => _json(200, [
          _view('a', 'مطاعم', icon: '/public/images/a.jpg', stores: 3, listed: 2),
          _view('b', 'لباس', hidden: true, order: 20),
        ]),
      );
      final list = await repository.categories();
      expect(server.requests.single.path, '/api/v1/admin/store-categories');
      expect(list.first.iconUrl, 'http://api/public/images/a.jpg');
      expect(list.first.storeCount, 3);
      expect(list.first.listedStoreCount, 2);
      expect(list.last.hidden, isTrue);
      expect(list.last.iconUrl, isNull);
      expect(list.last.deletable, isTrue);
    });

    test('sends the request id, the order and the visibility', () async {
      serve((options) {
        if (options.path.endsWith('/order')) {
          return _json(200, [_view('b', 'لباس'), _view('a', 'مطاعم')]);
        }
        return _json(200, _view('a', 'مطاعم'));
      });
      await repository.create('مطاعم', requestId: 'r-1');
      await repository.reorder(['b', 'a']);
      await repository.setHidden('a', true);
      Object? body(int i) {
        final data = server.requests[i].data;
        return data is String ? jsonDecode(data) : data;
      }

      expect(body(0), {
        'requestId': 'r-1',
        'name': 'مطاعم',
      });
      expect(body(1), {
        'ids': ['b', 'a'],
      });
      expect(server.requests[2].path, '/api/v1/admin/store-categories/a/visibility');
      expect(body(2), {'hidden': true});
    });

    test('uploads the icon as the multipart part "file"', () async {
      final dir = await Directory.systemTemp.createTemp('icon');
      addTearDown(() async {
        // The upload may still hold the file open on Windows.
        try {
          await dir.delete(recursive: true);
        } on FileSystemException {
          // Left to the system's temporary folder cleanup.
        }
      });
      final file = File('${dir.path}/food.png')..writeAsBytesSync([1, 2, 3]);
      serve((_) => _json(200, _view('a', 'مطاعم', icon: '/i.jpg')));
      await repository.uploadIcon('a', file.path);
      final request = server.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/api/v1/admin/store-categories/a/icon');
      final form = request.data as FormData;
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'food.png');
      expect(form.files.single.value.contentType.toString(), 'image/png');
    });

    for (final (code, status, reason) in const [
      ('CATEGORY_NAME_TAKEN', 409, StoreCategoryFailure.nameTaken),
      ('INVALID_CATEGORY_NAME', 400, StoreCategoryFailure.invalidName),
      ('CATEGORY_HAS_STORES', 409, StoreCategoryFailure.hasStores),
      ('IMAGE_TOO_LARGE', 413, StoreCategoryFailure.imageTooLarge),
      ('IMAGE_TYPE_NOT_ALLOWED', 400, StoreCategoryFailure.imageType),
      ('INVALID_ORDER', 400, StoreCategoryFailure.invalidOrder),
    ]) {
      test('$code is reported as ${reason.name}', () async {
        serve((_) => _json(status, {'code': code, 'message': code}));
        await expectLater(
          repository.rename('a', 'x'),
          throwsA(isA<StoreCategoryException>().having((e) => e.reason, 'reason', reason)),
        );
      });
    }
  });

  group('controller', () {
    test('a creation retried after a lost answer keeps its request id', () async {
      final repository = _Categories([_food])..loseNextAnswer = true;
      final controller = StoreCategoriesController(repository);
      await controller.load();
      expect(await controller.create('ورود'), StoreCategoryFailure.network);
      expect(await controller.create(' ورود '), isNull);
      final ids = repository.calls
          .where((call) => call.startsWith('create'))
          .map((call) => call.split(' ').last)
          .toSet();
      expect(ids, hasLength(1));
      expect(controller.categories.map((c) => c.id), ['food', 'ورود']);
      expect(repository.rows, hasLength(2));
    });

    test('a move shows at once and saves the whole order', () async {
      final repository = _Categories([_food, _clothes, _empty]);
      final controller = StoreCategoriesController(repository);
      await controller.load();
      final saving = controller.move(2, 0);
      expect(controller.categories.map((c) => c.id), ['empty', 'food', 'clothes']);
      expect(await saving, isNull);
      expect(repository.calls.last, 'order empty,food,clothes');
    });

    test('a refused move puts the previous order back', () async {
      final repository = _Categories([_food, _clothes]);
      final controller = StoreCategoriesController(repository);
      await controller.load();
      repository.refuse = StoreCategoryFailure.invalidOrder;
      expect(await controller.move(0, 1), StoreCategoryFailure.invalidOrder);
      expect(controller.categories.map((c) => c.id), ['food', 'clothes']);
    });
  });

  group('screen', () {
    Future<_Categories> pump(
      WidgetTester tester,
      List<AdminStoreCategory> rows, {
      String? pickedIcon,
    }) async {
      final repository = _Categories(rows);
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeCategoryRepositoryProvider.overrideWithValue(repository)],
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: StoreCategoriesScreen(pickIcon: () async => pickedIcon),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repository;
    }

    Future<void> menu(WidgetTester tester, String id, String item) async {
      await tester.tap(find.byKey(ValueKey('store-category-menu-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item).last);
      await tester.pumpAndSettle();
    }

    testWidgets('lists every category with its stores and state', (tester) async {
      await pump(tester, [_food, _clothes, _empty]);
      expect(find.text('مطاعم'), findsOneWidget);
      expect(find.text('12 متجراً · 10 ظاهرة للأعضاء · بلا أيقونة'), findsOneWidget);
      expect(find.text('متجران · بلا أيقونة'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('store-category-state-empty'))).data,
        'مخفي',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('adds a category, then renames it', (tester) async {
      final repository = await pump(tester, [_food]);
      await tester.tap(find.byKey(const Key('store-category-add')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('store-category-name')), 'صيدليات');
      await tester.tap(find.byKey(const Key('store-category-name-save')));
      await tester.pumpAndSettle();
      expect(find.text('صيدليات'), findsOneWidget);
      expect(find.text('أُضيف التصنيف.'), findsOneWidget);

      await menu(tester, 'صيدليات', 'إعادة تسمية');
      await tester.enterText(find.byKey(const Key('store-category-name')), 'صيدلية');
      await tester.tap(find.byKey(const Key('store-category-name-save')));
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'rename صيدليات صيدلية');
      expect(find.text('صيدلية'), findsOneWidget);
    });

    testWidgets('hides a category and says why a name is refused', (tester) async {
      final repository = await pump(tester, [_food, _clothes]);
      await menu(tester, 'food', 'إخفاء من التطبيق');
      expect(repository.calls.last, 'hidden food true');
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('store-category-state-food'))).data,
        'مخفي',
      );

      repository.refuse = StoreCategoryFailure.nameTaken;
      await menu(tester, 'clothes', 'إعادة تسمية');
      await tester.enterText(find.byKey(const Key('store-category-name')), 'مطاعم');
      await tester.tap(find.byKey(const Key('store-category-name-save')));
      await tester.pumpAndSettle();
      expect(find.text('يوجد تصنيف بهذا الاسم.'), findsOneWidget);
      expect(find.text('لباس'), findsOneWidget);
    });

    testWidgets('only an empty category can be deleted', (tester) async {
      final repository = await pump(tester, [_food, _empty]);
      await tester.tap(find.byKey(const ValueKey('store-category-menu-food')));
      await tester.pumpAndSettle();
      final refused = find.text('الحذف للتصنيف الفارغ فقط؛ أخفِه بدلاً من ذلك.');
      expect(refused, findsOneWidget);
      await tester.tap(refused);
      await tester.pumpAndSettle();
      expect(repository.calls.where((c) => c.startsWith('delete')), isEmpty);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await menu(tester, 'empty', 'حذف');
      await tester.tap(find.byKey(const Key('store-category-delete-confirm')));
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'delete empty');
      expect(find.text('ورود'), findsNothing);
    });

    testWidgets('changes the icon with the picked picture', (tester) async {
      final picture = createTestPicture('food.png').path;
      final repository = await pump(tester, [_food], pickedIcon: picture);
      await menu(tester, 'food', 'تغيير الأيقونة');
      expect(repository.calls.where((c) => c.startsWith('icon')), isEmpty);
      await tester.tap(find.byKey(const Key('image-preview-confirm')));
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'icon food $picture');
      expect(find.text('حُفظت الأيقونة.'), findsOneWidget);
      expect(find.textContaining('بلا أيقونة'), findsNothing);
    });

    testWidgets('dragging a row saves the new order', (tester) async {
      final repository = await pump(tester, [_food, _clothes, _empty]);
      final handle = find.descendant(
        of: find.byKey(const ValueKey('store-category-empty')),
        matching: find.byIcon(Icons.drag_indicator),
      );
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      for (var step = 0; step < 10; step++) {
        await gesture.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(repository.calls.last, 'order empty,food,clothes');
    });
  });
}
