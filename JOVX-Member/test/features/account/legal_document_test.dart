import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:jovx_flutter_clean/features/account/data/legal_document_repository.dart';
import 'package:jovx_flutter_clean/features/account/presentation/legal_document_screen.dart';

class _Repository implements LegalDocumentRepository {
  _Repository(this.published);
  final String? published;
  final keys = <String>[];

  @override
  Future<String?> read(String key) async {
    keys.add(key);
    return published;
  }
}

void main() {
  Future<void> show(WidgetTester tester, _Repository repository, {required bool privacy}) async {
    await tester.pumpWidget(MaterialApp(home: LegalDocumentScreen(privacy: privacy, repository: repository)));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the text published on the server', (tester) async {
    final repository = _Repository('published text');
    await show(tester, repository, privacy: false);

    expect(repository.keys, ['terms']);
    expect(find.text('published text'), findsOneWidget);
  });

  testWidgets('falls back to the bundled copy when the server cannot be read', (tester) async {
    await show(tester, _Repository(null), privacy: true);

    expect(find.textContaining('تشرح هذه السياسة'), findsOneWidget);
  });

  test('an answer that cannot be parsed reads as unavailable', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..interceptors.add(InterceptorsWrapper(
        // A body without the expected fields makes the parser throw an Error.
        onRequest: (options, handler) => handler.resolve(
          Response<Map<String, dynamic>>(requestOptions: options, statusCode: 200, data: {'body': 7}),
        ),
      ));

    expect(await ApiLegalDocumentRepository(api: spring.JovxApi(dio)).read('privacy'), isNull);
  });
}
