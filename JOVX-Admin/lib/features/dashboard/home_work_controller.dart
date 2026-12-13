import 'package:flutter/foundation.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../support/domain/support.dart';
import '../support/presentation/support_strings.dart';
import '../support/presentation/support_ticket_rows.dart';

enum HomeWorkSection {
  grocery('دكان الحارة', AdminCapability.groceryOperations),
  store('متجر النقاط', AdminCapability.storeOperations),
  generalStore('المتجر العام', AdminCapability.storeOperations),
  support('خدمة العملاء', AdminCapability.supportOperations);

  const HomeWorkSection(this.label, this.capability);
  final String label;
  final AdminCapability capability;
  bool get isStore => this == store || this == generalStore;
  String get storeSection => this == store ? 'points' : 'general';
}

/// Independent snapshots: opening one section never fetches the other queues.
class HomeWorkController extends ChangeNotifier {
  HomeWorkController(this.repository, {required this.support});
  final AdminRepository repository;

  /// Customer service on the Spring API; read only when the support queue is fetched.
  final AdminSupportRepository Function() support;
  final snapshots = <HomeWorkSection, Map<String, dynamic>>{};
  final errors = <HomeWorkSection, String>{};
  final updatedAt = <HomeWorkSection, DateTime>{};
  final _pending = <HomeWorkSection, Future<void>>{};
  bool _disposed = false;

  bool busy(HomeWorkSection section) => _pending.containsKey(section);

  Future<void> refresh(
    HomeWorkSection section, {
    bool afterAction = false,
  }) async {
    final running = _pending[section];
    if (running != null) {
      await running;
      // A mutation must be followed by a snapshot newer than the mutation.
      if (afterAction && !_disposed) await refresh(section);
      return;
    }
    if (_disposed) return;
    final future = _fetch(section);
    _pending[section] = future;
    _notify();
    await future;
  }

  Future<void> _fetch(HomeWorkSection section) async {
    try {
      final data = await switch (section) {
        HomeWorkSection.grocery => repository.groceryOrderOperations(),
        HomeWorkSection.store || HomeWorkSection.generalStore =>
          repository.orders(section: section.storeSection),
        HomeWorkSection.support => _supportSnapshot(),
      };
      if (_disposed) return;
      snapshots[section] = data;
      errors.remove(section);
      updatedAt[section] = DateTime.now();
    } on AdminApiException catch (error) {
      errors[section] = adminErrorText(error);
    } on SupportFailure catch (failure) {
      errors[section] = const SupportStrings().failure(failure.kind);
    } catch (_) {
      errors[section] = 'تعذر الاتصال. حاول مرة أخرى.';
    } finally {
      _pending.remove(section);
      _notify();
    }
  }

  /// Every ticket, newest activity first, in the row shape of the other queues.
  Future<Map<String, dynamic>> _supportSnapshot() async => {
    'rows': [for (final ticket in await support().listTickets()) supportTicketRow(ticket)],
  };

  Future<void> loadOlderStoreOrders([
    HomeWorkSection section = HomeWorkSection.store,
  ]) async {
    if (!section.isStore) return;
    if (busy(section) || _disposed) return;
    final future = _olderStoreOrders(section);
    _pending[section] = future;
    _notify();
    await future;
  }

  Future<void> _olderStoreOrders(HomeWorkSection section) async {
    try {
      final existing = mapList(snapshots[section]?['orders']);
      final page = await repository.olderOrders(
        existing.length,
        section: section.storeSection,
      );
      if (_disposed) return;
      final ids = existing.map((row) => row['id']).toSet();
      snapshots[section] = {
        ...page,
        'orders': [
          ...existing,
          ...mapList(page['orders']).where((row) => ids.add(row['id'])),
        ],
      };
      errors.remove(section);
    } on AdminApiException catch (error) {
      errors[section] = adminErrorText(error);
    } catch (_) {
      errors[section] = 'تعذر تحميل الطلبات الأقدم.';
    } finally {
      _pending.remove(section);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

const homeClosedStatuses = {'delivered', 'completed', 'cancelled', 'refunded'};

List<Map<String, dynamic>> homeRows(
  HomeWorkSection section,
  Map<String, dynamic> data,
) {
  return switch (section) {
    HomeWorkSection.grocery => [
      ...mapList(data['active_rows']),
      ...mapList(data['rows']),
    ],
    HomeWorkSection.store ||
    HomeWorkSection.generalStore => mapList(data['orders']),
    HomeWorkSection.support => mapList(data['rows']),
  };
}

Map<String, String> homeFilters(HomeWorkSection section) => switch (section) {
  HomeWorkSection.support => const {
    'waiting_support': 'بانتظار الدعم',
    'waiting_member': 'بانتظار العضو',
    'closed': 'مغلقة',
    'all': 'الكل',
  },
  HomeWorkSection.store || HomeWorkSection.generalStore => const {
    'active': 'الحالية',
    'new': 'الجديدة',
    'preparing': 'قيد التجهيز',
    'ready': 'جاهزة للاستلام',
    'history': 'السجل',
  },
  _ => const {
    'active': 'الحالية',
    'new': 'الجديدة',
    'preparing': 'قيد التجهيز',
    'ready': 'جاهزة / بالطريق',
    'history': 'السجل',
  },
};

bool homeMatches(
  HomeWorkSection section,
  Map<String, dynamic> row,
  String filter,
) {
  final status = s(row['status']);
  if (section == HomeWorkSection.support) {
    return filter == 'all' || status == filter;
  }
  if (filter == 'active') return !homeClosedStatuses.contains(status);
  if (filter == 'history') return homeClosedStatuses.contains(status);
  if (homeClosedStatuses.contains(status)) return false;
  final statuses = section.isStore
      ? {status, ...mapList(row['suborders']).map((sub) => s(sub['status']))}
      : {status};
  final allowed = switch (filter) {
    'new' => const {'placed', 'confirmed', 'pending'},
    'preparing' => const {
      'accepted',
      'preparing',
      'picking',
      'awaiting_substitution',
      'picked',
      'packed',
    },
    'ready' => const {'ready', 'out_for_delivery'},
    _ => const <String>{},
  };
  return statuses.any(allowed.contains);
}
