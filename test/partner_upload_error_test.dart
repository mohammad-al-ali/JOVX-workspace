import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/partner_mode/data/partner_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_models.dart';

void main() {
  test('upload error includes server code and status without bearer token', () {
    final text = partnerUploadErrorText(
      JovxApiException(
        'IMAGE_UPLOAD_FAILED',
        status: 502,
        data: const {
          'detail': 'Storage timeout Bearer secret-token-value',
        },
      ),
    );

    expect(text, contains('IMAGE_UPLOAD_FAILED'));
    expect(text, contains('HTTP 502'));
    expect(text, contains('Storage timeout'));
    expect(text, isNot(contains('secret-token-value')));
  });

  test('upload validates the selected cache path before reading a session',
      () async {
    await expectLater(
      PartnerRepository().uploadStoreProductImage(
        productId: 'bd77fbcd-807e-4453-a106-a21a2df06a94',
        filePath: '/path/that/does/not/exist/jovx-product.jpg',
        sortOrder: 0,
      ),
      throwsA(
        isA<JovxApiException>().having(
          (error) => error.code,
          'code',
          'IMAGE_FILE_MISSING',
        ),
      ),
    );
  });
}
