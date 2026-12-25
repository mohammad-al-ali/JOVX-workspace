/// The partner's employees: who may sell for the store and what each may do. The owner only; the server refuses
/// others, decides which permissions a partner may hand out, and checks every one of them itself.
abstract interface class PartnerEmployeesRepository {
  Future<List<PartnerEmployee>> employees();

  /// The permissions the partner may give, with the server's own Arabic names.
  Future<List<PartnerEmployeePermission>> permissions();

  /// Not safe to retry blindly: after a lost answer the account may exist already.
  Future<void> create(NewPartnerEmployee employee);

  /// Replaces all the employee's permissions with [permissions].
  Future<void> setPermissions(String employeeId, Set<String> permissions);

  /// Stopping an employee ends their sessions at once.
  Future<void> setActive(String employeeId, {required bool active});

  /// Ends the employee's sessions: they sign in again with [pin].
  Future<void> changePin(String employeeId, String pin);
}

final class PartnerEmployeePermission {
  const PartnerEmployeePermission({required this.key, required this.name, this.description = ''});

  final String key;
  final String name;
  final String description;
}

final class PartnerEmployee {
  const PartnerEmployee({
    required this.id,
    required this.name,
    required this.phone,
    required this.active,
    required this.permissions,
    this.storeIds = const {},
    this.stoppedByAdministration = false,
    this.administrationReason = '',
  });

  final String id;
  final String name;
  final String phone;
  final bool active;
  final Set<String> permissions;
  final Set<String> storeIds;

  /// Only the administration may lift its own stop.
  final bool stoppedByAdministration;
  final String administrationReason;
}

final class NewPartnerEmployee {
  const NewPartnerEmployee({
    required this.name,
    required this.phone,
    required this.pin,
    required this.storeIds,
    required this.permissions,
  });

  final String name;

  /// As typed; the server normalises and validates it.
  final String phone;
  final String pin;
  final Set<String> storeIds;
  final Set<String> permissions;
}
