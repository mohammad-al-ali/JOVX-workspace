import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/features/points/data/points_repository.dart';
import 'package:jovx_flutter_clean/features/points/domain/points_models.dart';

class PendingPoints extends PointsRepository {
  final pending = <Completer<PointsSnapshot>>[];
  @override
  Future<PointsSnapshot> load() {
    final request = Completer<PointsSnapshot>();
    pending.add(request);
    return request.future;
  }
}

class WalletController extends JovxController {
  bool signedIn = true;
  WalletController(PointsRepository repository) : super(pointsRepo: repository);
  @override
  bool get loggedIn => signedIn;
}

void main() {
  test('wallet refresh notifies home and ignores an older in-flight balance', () async {
    final repo = PendingPoints();
    final controller = WalletController(repo);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final older = controller.refreshPointsBalance();
    final newer = controller.refreshPointsBalance();
    repo.pending[1].complete(PointsSnapshot.fromJson({'balance': 20}));
    await newer;
    repo.pending[0].complete(PointsSnapshot.fromJson({'balance': 10}));
    await older;
    expect(controller.pointsBalance, 20);
    expect(notifications, 1);
  });

  test('logout prevents an in-flight reward balance from restoring account data', () async {
    final repo = PendingPoints();
    final controller = WalletController(repo);
    addTearDown(controller.dispose);
    final request = controller.refreshPointsBalance();
    controller.signedIn = false;
    repo.pending.single.complete(PointsSnapshot.fromJson({'balance': 99}));
    await request;
    expect(controller.pointsBalance, 0);
  });
}
