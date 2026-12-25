import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../domain/partner_employees_repository.dart';

/// [PartnerEmployeesRepository] on the Spring API (`/partner/employees`, `/partner/employee-permissions`; role
/// `PARTNER`). The [api] must carry the partner's session (`partnerJovxApiProvider`).
final class ApiPartnerEmployeesRepository implements PartnerEmployeesRepository {
  ApiPartnerEmployeesRepository({required spring.JovxApi api}) : _api = api;

  final spring.JovxApi _api;

  @override
  Future<List<PartnerEmployee>> employees() => _call(() async {
    final list = await _api.employeeController.list();
    return [
      for (final e in list)
        if ((e.userId ?? '').isNotEmpty)
          PartnerEmployee(
            id: e.userId!,
            name: (e.name ?? '').trim(),
            phone: (e.phone ?? '').trim(),
            active: e.status == 'ACTIVE',
            permissions: {...?e.permissions},
            storeIds: {...?e.storeIds},
            stoppedByAdministration: e.suspendedByAdministration ?? false,
            administrationReason: (e.administrationReason ?? '').trim(),
          ),
    ];
  });

  @override
  Future<List<PartnerEmployeePermission>> permissions() => _call(() async {
    final list = await _api.employeeController.catalog();
    return [
      for (final p in list)
        if (p['key'] case final String key)
          PartnerEmployeePermission(
            key: key,
            name: p['name_ar'] as String? ?? key,
            description: p['description_ar'] as String? ?? '',
          ),
    ];
  });

  @override
  Future<void> create(NewPartnerEmployee employee) => _call(
    () => _api.employeeController.create1(
      body: spring.CreateEmployeeRequest(
        name: employee.name.trim(),
        phone: employee.phone.trim(),
        pin: employee.pin,
        storeIds: employee.storeIds.toList(),
        permissions: employee.permissions.toList(),
      ),
    ),
  );

  @override
  Future<void> setPermissions(String employeeId, Set<String> permissions) => _call(
    () => _api.employeeController.permissions(
      userId: employeeId,
      body: spring.EmployeePermissionsRequest(permissions: permissions.toList()),
    ),
  );

  @override
  Future<void> setActive(String employeeId, {required bool active}) => _call(
    () => _api.employeeController.status(
      userId: employeeId,
      body: spring.StatusRequest(status: active ? 'ACTIVE' : 'SUSPENDED'),
    ),
  );

  @override
  Future<void> changePin(String employeeId, String pin) => _call(
    () => _api.employeeController.pin(userId: employeeId, body: spring.EmployeePinRequest(pin: pin)),
  );

  static Future<T> _call<T>(Future<T> Function() send) async {
    try {
      return await send();
    } catch (error) {
      throw legacyApiException(error);
    }
  }
}
