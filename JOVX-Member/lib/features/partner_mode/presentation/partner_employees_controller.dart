import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partner_employees_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_employees_repository.dart';
import '../domain/partner_store_repository.dart';
import 'partner_home_controller.dart';

/// The Arabic sentence for what the server (or the network) answered to a change.
String partnerEmployeesErrorText(Object error) {
  if (error is JovxApiException) {
    final known = JovxPartnerEmployeesStrings.errors[error.code];
    if (known != null) return known;
    if (error.status == 403) return JovxPartnerEmployeesStrings.errors['FORBIDDEN']!;
  }
  return JovxPartnerEmployeesStrings.unknownError;
}

/// What the employees pages show, read together.
final class PartnerTeam {
  const PartnerTeam({required this.employees, required this.permissions, required this.stores});

  final List<PartnerEmployee> employees;
  final List<PartnerEmployeePermission> permissions;

  /// The stores an employee may be given: the active ones only, as the server demands.
  final List<PartnerStore> stores;
}

/// The partner's employees as the server last returned them. Every change is sent, then the list is read again.
/// A change throws the server's refusal, so its form can show it.
class PartnerEmployeesController extends ChangeNotifier {
  PartnerEmployeesController({required this.repository, required this.stores});

  final PartnerEmployeesRepository repository;
  final PartnerStoreRepository stores;

  PartnerSection<PartnerTeam> team = const PartnerSection.loading();
  bool _disposed = false;

  Future<void> load() async {
    team = PartnerSection.loading(team.value);
    _notify();
    try {
      final (employees, permissions, all) = await (
        repository.employees(),
        repository.permissions(),
        stores.stores(),
      ).wait;
      team = PartnerSection.ready(
        PartnerTeam(
          employees: employees,
          permissions: permissions,
          stores: [
            for (final s in all)
              if (s.status == 'ACTIVE') s,
          ],
        ),
      );
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?, AsyncError?)> catch (error) {
      final (a, b, c) = error.errors;
      team = PartnerSection.failed(partnerHomeFailureOf((a ?? b ?? c)!.error), team.value);
    } catch (error) {
      team = PartnerSection.failed(partnerHomeFailureOf(error), team.value);
    }
    _notify();
  }

  PartnerEmployee? byId(String id) => team.value?.employees.where((e) => e.id == id).firstOrNull;

  /// The list is read again also after a failure: a lost answer may hide an account that was created.
  Future<void> create(NewPartnerEmployee employee) async {
    try {
      await repository.create(employee);
    } finally {
      await load();
    }
  }

  Future<void> setPermissions(String id, Set<String> permissions) async {
    await repository.setPermissions(id, permissions);
    await load();
  }

  Future<void> setActive(String id, {required bool active}) async {
    await repository.setActive(id, active: active);
    await load();
  }

  Future<void> changePin(String id, String pin) => repository.changePin(id, pin);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
