import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/points_store/domain/points_store_repository.dart';

PointsStoreProduct product(
  int n, {
  String imageUrl = '',
  int price = 500,
  String place = 'فرع دمشق',
  int months = 3,
}) =>
    PointsStoreProduct(
      id: 'p$n',
      name: 'مكافأة $n',
      pointsPrice: price,
      pickupPlace: place,
      pickupMonths: months,
      imageUrl: imageUrl,
    );

RewardReservation reservation(
  int n, {
  RewardReservationStatus status = RewardReservationStatus.ready,
  String? cancelReason,
  DateTime? deliveredAt,
  DateTime? cancelledAt,
}) =>
    RewardReservation(
      id: 'r$n',
      status: status,
      productId: 'p$n',
      productName: 'مكافأة $n',
      pointsPaid: 500,
      pickupPlace: 'فرع دمشق',
      reservedAt: DateTime.utc(2026, 12, 20, 10),
      lastDay: DateTime.utc(2027, 3, 20),
      expiresAt: DateTime.utc(2027, 3, 20, 20, 59, 59),
      deliveredAt: deliveredAt,
      cancelledAt: cancelledAt,
      cancelReason: cancelReason,
    );

/// A scripted [PointsStoreRepository].
class FakePointsStoreRepository implements PointsStoreRepository {
  List<PointsStoreProduct> catalogue = [];
  List<RewardReservation> mine = [];
  bool moreProducts = false;
  bool moreReservations = false;

  /// Thrown by the next call of each kind, then cleared when [failOnce] is true.
  Object? productsFailure;
  Object? reserveFailure;
  Object? reservationsFailure;
  bool failOnce = true;

  /// Held open: the call answers only once this completes.
  Completer<void>? reserveGate;

  final productOffsets = <int>[];
  final reservationOffsets = <int>[];
  final reserveCalls = <({String requestId, String productId})>[];

  @override
  Future<PointsStoreProductPage> products({int offset = 0, int limit = 20}) async {
    productOffsets.add(offset);
    final failure = productsFailure;
    if (failure != null) {
      if (failOnce) productsFailure = null;
      throw failure;
    }
    return PointsStoreProductPage(items: catalogue.skip(offset).toList(), hasMore: moreProducts && offset == 0);
  }

  @override
  Future<RewardReservation> reserve({required String requestId, required String productId}) async {
    reserveCalls.add((requestId: requestId, productId: productId));
    await reserveGate?.future;
    final failure = reserveFailure;
    if (failure != null) {
      if (failOnce) reserveFailure = null;
      throw failure;
    }
    final n = int.parse(productId.substring(1));
    return reservation(n);
  }

  @override
  Future<RewardReservationPage> myReservations({int offset = 0, int limit = 20}) async {
    reservationOffsets.add(offset);
    final failure = reservationsFailure;
    if (failure != null) {
      if (failOnce) reservationsFailure = null;
      throw failure;
    }
    return RewardReservationPage(items: mine.skip(offset).toList(), hasMore: moreReservations && offset == 0);
  }
}

class GuestController extends JovxController {
  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async => refreshes++;
  @override
  Future<void> refreshMember() async {}

  int refreshes = 0;
}

class HolderController extends GuestController {
  @override
  bool get loggedIn => true;
  @override
  bool get isFamilyAccount => false;
  @override
  int get pointsBalance => 1200;
}

class FamilyController extends HolderController {
  @override
  bool get isFamilyAccount => true;
}

Widget app(Widget home) => MaterialApp(
      // Still frames: the glow of an affordable product never ends, and pumpAndSettle would wait for it.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: home,
    );
