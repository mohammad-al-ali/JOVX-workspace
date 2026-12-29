import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:jovx_admin_flutter/features/points_store/domain/points_store.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class FakeServer implements HttpClientAdapter {
  FakeServer(this.respond);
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

class NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

ResponseBody jsonResponse(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Object? bodyOf(RequestOptions options) {
  final data = options.data;
  return data is String ? jsonDecode(data) : data;
}

Map<String, Object?> productJson(
  String id, {
  String name = 'سماعة',
  int stock = 5,
  String visibility = 'PUBLISHED',
  String? image,
}) => {
  'id': id,
  'name': name,
  'imageUrl': ?image,
  'pointsPrice': 100,
  'stock': stock,
  'pickupPlace': 'الفرع الرئيسي',
  'pickupMonths': 3,
  'visibility': visibility,
  'shown': visibility == 'PUBLISHED' && stock > 0,
  'createdBy': 'c1',
  'createdAt': '2026-12-01T10:00:00Z',
  'updatedAt': '2026-12-01T10:00:00Z',
};

Map<String, Object?> reservationJson(
  String id, {
  String status = 'READY',
  String? reason,
}) => {
  'id': id,
  'status': status,
  'productId': 'p1',
  'productName': 'سماعة',
  'pointsPaid': 100,
  'pickupPlace': 'الفرع الرئيسي',
  'reservedAt': '2026-12-01T10:00:00Z',
  'lastDay': '2027-03-01',
  'expiresAt': '2027-03-01T21:00:00Z',
  'memberAccountId': 'm1',
  'memberName': 'سارة',
  'memberNumber': '1001',
  'cancelReason': ?reason,
};

RewardProduct sampleProduct(
  String id, {
  String name = 'سماعة',
  int stock = 5,
  bool published = true,
  String? image,
}) => RewardProduct(
  id: id,
  name: name,
  imageUrl: image,
  pointsPrice: 100,
  stock: stock,
  pickupPlace: 'الفرع الرئيسي',
  pickupMonths: 3,
  visibility: published ? RewardVisibility.published : RewardVisibility.hidden,
  shown: published && stock > 0,
);

RewardReservation sampleReservation(
  String id, {
  ReservationStatus status = ReservationStatus.ready,
  String? name = 'سارة',
  String? reason,
}) => RewardReservation(
  id: id,
  status: status,
  productName: 'سماعة',
  pointsPaid: 100,
  pickupPlace: 'الفرع الرئيسي',
  reservedAt: DateTime.utc(2026, 12, 1, 10),
  lastDay: '2027-03-01',
  memberName: name,
  memberNumber: '1001',
  cancelReason: reason,
);

/// In memory, like the server.
class FakePointsStore implements PointsStoreRepository {
  List<RewardProduct> products_;
  List<RewardReservation> reservations_;
  FakePointsStore({
    List<RewardProduct>? products,
    List<RewardReservation>? reservations,
  }) : products_ = products ?? [],
       reservations_ = reservations ?? [];

  final calls = <String>[];
  PointsStoreFailure? refuse;
  PointsStoreFailure? refuseListing;
  PointsStoreFailure? refuseImage;
  PickupScan? nextScan;

  /// Every creation request id received, in order.
  final requestIds = <String>[];
  final _created = <String, RewardProduct>{};

  /// A creation saves, then its answer is lost (once).
  bool loseNextCreateAnswer = false;

  /// Reading one product fails (the reload after a stock conflict).
  PointsStoreFailure? refuseReload;

  /// When set, the call waits for it before answering.
  Completer<void>? holdDeliver, holdCreate, holdPublish, holdCancel, holdUpdate;

  /// Per-call scans: when set, [scan] answers these in order.
  final scans = <PickupScan>[];

  /// Awaited before a reservations read answers (to order slow answers).
  Future<void> Function(ReservationStatus? status, int offset)? onReservations;

  /// The stock the server holds now, when it differs from the screen's.
  int? serverStock;

  Never _refuse() {
    final reason = refuse!;
    refuse = null;
    throw PointsStoreException(reason);
  }

  @override
  Future<PointsStorePage<RewardProduct>> products({
    String search = '',
    RewardVisibility? visibility,
    int offset = 0,
  }) async {
    final asked = [
      if (search.isNotEmpty) search,
      if (visibility != null) visibility.name,
    ];
    calls.add(['products', ...asked, '$offset'].join(' '));
    if (refuseListing != null) throw PointsStoreException(refuseListing!);
    final found = [
      for (final p in products_)
        if (p.name.contains(search) &&
            (visibility == null || p.visibility == visibility))
          p,
    ];
    return PointsStorePage(
      items: found.skip(offset).take(2).toList(),
      total: found.length,
    );
  }

  @override
  Future<RewardProduct> createProduct(
    RewardProductDraft draft, {
    required bool published,
    required String requestId,
  }) async {
    calls.add('create ${draft.name} ${draft.pickupMonths} $published');
    requestIds.add(requestId);
    await holdCreate?.future;
    if (refuse != null) _refuse();
    // The server answers a repeated request id with the first product.
    final first = _created[requestId];
    if (first != null) return first;
    final created = RewardProduct(
      id: 'new-${products_.length}',
      name: draft.name,
      description: draft.description,
      pointsPrice: draft.pointsPrice,
      stock: draft.stock,
      pickupPlace: draft.pickupPlace,
      pickupMonths: draft.pickupMonths,
      visibility: published ? RewardVisibility.published : RewardVisibility.hidden,
      shown: published && draft.stock > 0,
    );
    products_ = [created, ...products_];
    _created[requestId] = created;
    if (loseNextCreateAnswer) {
      loseNextCreateAnswer = false;
      throw const PointsStoreException(PointsStoreFailure.network);
    }
    return created;
  }

  @override
  Future<RewardProduct> product(String id) async {
    calls.add('product $id');
    if (refuseReload != null) throw PointsStoreException(refuseReload!);
    final current = products_.firstWhere((p) => p.id == id);
    return serverStock == null
        ? current
        : sampleProduct(id, stock: serverStock!, name: current.name);
  }

  @override
  Future<RewardProduct> updateProduct(
    String id,
    RewardProductDraft draft, {
    required int expectedStock,
  }) async {
    calls.add('update $id ${draft.stock} expected $expectedStock');
    await holdUpdate?.future;
    if (serverStock != null && serverStock != expectedStock) {
      throw const PointsStoreException(PointsStoreFailure.stockChanged);
    }
    if (refuse != null) _refuse();
    final updated = RewardProduct(
      id: id,
      name: draft.name,
      description: draft.description,
      imageUrl: products_.firstWhere((p) => p.id == id).imageUrl,
      pointsPrice: draft.pointsPrice,
      stock: draft.stock,
      pickupPlace: draft.pickupPlace,
      pickupMonths: draft.pickupMonths,
      visibility: products_.firstWhere((p) => p.id == id).visibility,
      shown: draft.stock > 0,
    );
    products_ = [for (final p in products_) p.id == id ? updated : p];
    return updated;
  }

  @override
  Future<RewardProduct> uploadImage(String id, String filePath) async {
    calls.add('image $id $filePath');
    if (refuseImage != null) throw PointsStoreException(refuseImage!);
    final current = products_.firstWhere((p) => p.id == id);
    final updated = sampleProduct(
      id,
      name: current.name,
      stock: current.stock,
      published: current.published,
      image: 'http://test/$filePath',
    );
    products_ = [for (final p in products_) p.id == id ? updated : p];
    return updated;
  }

  @override
  Future<RewardProduct> setPublished(String id, bool published) async {
    calls.add('published $id $published');
    await holdPublish?.future;
    if (refuse != null) _refuse();
    final current = products_.firstWhere((p) => p.id == id);
    final updated = sampleProduct(
      id,
      name: current.name,
      stock: current.stock,
      published: published,
    );
    products_ = [for (final p in products_) p.id == id ? updated : p];
    return updated;
  }

  @override
  Future<PointsStorePage<RewardReservation>> reservations({
    ReservationStatus? status,
    String? search,
    int offset = 0,
  }) async {
    calls.add('reservations ${status?.name} ${search ?? ''} $offset');
    await onReservations?.call(status, offset);
    if (refuseListing != null) throw PointsStoreException(refuseListing!);
    final all = [
      for (final r in reservations_)
        if ((status == null || r.status == status) &&
            ((search ?? '').isEmpty || (r.memberName ?? '').contains(search!)))
          r,
    ];
    return PointsStorePage(
      items: all.skip(offset).take(2).toList(),
      total: all.length,
    );
  }

  @override
  Future<RewardReservation> cancel(String reservationId, String reason) async {
    calls.add('cancel $reservationId $reason');
    await holdCancel?.future;
    if (refuse != null) _refuse();
    final updated = sampleReservation(
      reservationId,
      status: ReservationStatus.cancelled,
      reason: reason,
    );
    reservations_ = [
      for (final r in reservations_) r.id == reservationId ? updated : r,
    ];
    return updated;
  }

  @override
  Future<PickupScan> scan(String code) async {
    calls.add('scan $code');
    if (refuse != null) _refuse();
    return scans.isNotEmpty ? scans.removeAt(0) : nextScan!;
  }

  @override
  Future<RewardReservation> deliver(String scanId, String reservationId) async {
    calls.add('deliver $scanId $reservationId');
    await holdDeliver?.future;
    if (refuse != null) _refuse();
    return sampleReservation(reservationId, status: ReservationStatus.delivered);
  }
}

PickupScan scanOf(List<PickupReservation> reservations, {String id = 'scan-1'}) => PickupScan(
  id: id,
  expiresAt: DateTime.utc(2026, 12, 20, 10, 5),
  member: const ScannedMember(
    name: 'سارة',
    memberNumber: '1001',
    maskedCard: '**** 4321',
  ),
  reservations: reservations,
);

PickupReservation pickup(String id, String name) => PickupReservation(
  id: id,
  productName: name,
  pointsPaid: 100,
  pickupPlace: 'الفرع الرئيسي',
  lastDay: '2027-03-01',
);
