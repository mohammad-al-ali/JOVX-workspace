import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as api_client;
import 'package:jovx_api_client/jovx_api_client.dart' show ApiFailure, JovxApi;

import '../domain/points_report.dart';

/// [PointsReportRepository] on `GET /admin/points/overview` and
/// `GET /admin/wallets/report`.
final class ApiPointsReportRepository implements PointsReportRepository {
  ApiPointsReportRepository(this.api);

  final JovxApi api;

  @override
  Future<PointsOverview> overview() => _call(() async {
    final view = await api.pointsOverviewController.pointsOverview();
    return PointsOverview(
      all: _amounts(view.all),
      partners: _amounts(view.partners),
      members: _amounts(view.members),
      holders: [for (final holder in view.holders ?? const <api_client.PointsHolder>[]) _holder(holder)],
    );
  });

  @override
  Future<PointsPeriod> period({DateTime? from, DateTime? to}) => _call(() async {
    final report = await api.walletController.report(
      from: from == null ? null : _day(from),
      to: to == null ? null : _day(to),
    );
    return PointsPeriod(
      from: DateTime.parse(report.from!),
      to: DateTime.parse(report.to!),
      bought: report.bought ?? 0,
      granted: report.granted ?? 0,
      refunded: report.refunded ?? 0,
      partners: [
        for (final row in report.rows ?? const <api_client.PointsReportRow>[])
          PartnerMovement(
            partnerId: row.partnerId ?? '',
            name: row.partnerName ?? '',
            bought: row.bought ?? 0,
            granted: row.granted ?? 0,
            refunded: row.refunded ?? 0,
          ),
      ],
    );
  });

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static PointsAmounts _amounts(api_client.PointsAmounts? view) => PointsAmounts(
    total: view?.total ?? 0,
    active: view?.active ?? 0,
    frozen: view?.frozen ?? 0,
  );

  static PointsHolder _holder(api_client.PointsHolder view) => PointsHolder(
    kind: view.kind?.toJson() == 'PARTNER' ? PointsHolderKind.partner : PointsHolderKind.member,
    id: view.id ?? '',
    name: view.name ?? '',
    memberNumber: view.memberNumber,
    state: switch (view.state?.toJson()) {
      'ACTIVE' => PointsHolderState.active,
      'PARTNER_STOPPED' => PointsHolderState.partnerStopped,
      'MEMBERSHIP_ENDED' => PointsHolderState.membershipEnded,
      'MEMBER_STOPPED' => PointsHolderState.memberStopped,
      _ => PointsHolderState.unknown,
    },
    points: _amounts(view.points),
  );

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw PointsReportException(switch (failure.code) {
        'INVALID_PERIOD' => PointsReportFailure.invalidPeriod,
        _ when failure.isNetwork => PointsReportFailure.network,
        _ when failure.isUnauthenticated => PointsReportFailure.sessionEnded,
        _ when failure.isForbidden => PointsReportFailure.forbidden,
        _ => PointsReportFailure.unknown,
      });
    }
  }
}
