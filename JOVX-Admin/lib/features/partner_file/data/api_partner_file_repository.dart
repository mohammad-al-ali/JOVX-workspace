import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../partners_list/domain/partners_list.dart';
import '../domain/partner_file.dart';

/// [PartnerFileRepository] on `GET /admin/partners/{id}`, `/employees`,
/// `/activate`, `PUT /status`, `/discount`, `/pin`,
/// `/employees/{userId}/status` and `POST /termination`.
final class ApiPartnerFileRepository implements PartnerFileRepository {
  ApiPartnerFileRepository(this.api);

  final JovxApi api;

  PartnerManagementControllerClient get _partners => api.partnerManagementController;

  @override
  Future<PartnerFile> load(String partnerId) => _call(() async {
    final detail = await _partners.detail(partnerId: partnerId);
    final stores = [for (final store in detail.stores ?? const <StoreDetail>[]) ?_store(store)];
    final owner = (detail.ownerName ?? '').trim();
    return PartnerFile(
      id: detail.partnerId ?? partnerId,
      name: stores.isNotEmpty && stores.first.name.isNotEmpty ? stores.first.name : owner,
      ownerName: owner,
      phone: (detail.phone ?? '').trim(),
      status: PartnerStatus.parse(detail.status),
      statusReason: (detail.statusReason ?? '').trim(),
      statusChangedAt: detail.statusChangedAt,
      discountPercent: detail.minimumDiscountPercent,
      tier: detail.tier ?? '',
      tierExpiresOn: DateTime.tryParse(detail.tierExpiresOn ?? ''),
      pointsPercent: detail.pointsPercent,
      contactPhone: _blankToNull(detail.partnerContactPhone),
      stores: stores,
    );
  });

  @override
  Future<List<PartnerEmployee>> employees(String partnerId) => _call(() async {
    final rows = await _partners.partnerEmployees(partnerId: partnerId);
    return [
      for (final row in rows)
        if ((row.userId ?? '').isNotEmpty)
          PartnerEmployee(
            id: row.userId!,
            name: (row.name ?? '').trim(),
            phone: (row.phone ?? '').trim(),
            active: row.status == 'ACTIVE',
            suspendedByAdministration: row.suspendedByAdministration ?? false,
            administrationReason: (row.administrationReason ?? '').trim(),
            storeCount: row.storeIds?.length ?? 0,
          ),
    ];
  });

  @override
  Future<void> activate(String partnerId) =>
      _call(() => api.partnerController.activate(id: partnerId));

  @override
  Future<void> suspend(String partnerId, String reason) => _call(
    () => _partners.partnerStatus(
      partnerId: partnerId,
      body: PartnerStatusRequest(status: 'SUSPENDED', reason: reason.trim()),
    ),
  );

  @override
  Future<void> reactivate(String partnerId) => _call(
    () => _partners.partnerStatus(
      partnerId: partnerId,
      body: const PartnerStatusRequest(status: 'ACTIVE'),
    ),
  );

  @override
  Future<void> terminate(String partnerId, String reason) => _call(
    () => _partners.terminate(
      partnerId: partnerId,
      body: TerminationRequest(reason: reason.trim()),
    ),
  );

  @override
  Future<void> setDiscount(String partnerId, num percent) => _call(
    () => _partners.discount(
      partnerId: partnerId,
      body: DiscountRequest(discountPercent: percent),
    ),
  );

  @override
  Future<void> resetPin(String partnerId, String pin) => _call(
    () => _partners.resetPin(partnerId: partnerId, body: EmployeePinRequest(pin: pin)),
  );

  @override
  Future<void> setEmployeeSuspended(
    String partnerId,
    String employeeId, {
    required bool suspended,
    String reason = '',
  }) => _call(
    () => _partners.employeeStatus(
      partnerId: partnerId,
      userId: employeeId,
      body: EmployeeAdminStatusRequest(
        status: suspended ? 'SUSPENDED' : 'ACTIVE',
        reason: suspended ? reason.trim() : null,
      ),
    ),
  );

  static PartnerStore? _store(StoreDetail store) {
    final id = store.id ?? '';
    if (id.isEmpty) return null;
    return PartnerStore(
      id: id,
      name: (store.name ?? '').trim(),
      category: (store.categoryName ?? '').trim(),
      city: (store.cityName ?? '').trim(),
      area: (store.addressName ?? '').trim(),
      addressDetails: (store.addressDetails ?? '').trim(),
      status: store.status ?? '',
      hasLocation: store.latitude != null && store.longitude != null,
    );
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw PartnerFileException(switch (failure.code) {
        'PARTNER_NOT_FOUND' || 'EMPLOYEE_NOT_FOUND' => PartnerFileFailure.notFound,
        'PARTNER_TERMINATED' => PartnerFileFailure.terminated,
        'PARTNER_NOT_ACTIVATED' => PartnerFileFailure.notActivated,
        'PARTNER_NOT_PENDING' || 'INITIAL_REGISTRATION_REQUIRED' => PartnerFileFailure.notPending,
        'REASON_REQUIRED' => PartnerFileFailure.reasonRequired,
        'PIN_TOO_WEAK' => PartnerFileFailure.weakPin,
        'INVALID_DISCOUNT_PRECISION' => PartnerFileFailure.invalidDiscount,
        _ when failure.isNetwork => PartnerFileFailure.network,
        _ when failure.isUnauthenticated => PartnerFileFailure.sessionEnded,
        _ when failure.isForbidden => PartnerFileFailure.forbidden,
        _ when failure.status == 400 => PartnerFileFailure.invalidRequest,
        _ => PartnerFileFailure.unknown,
      });
    }
  }
}
