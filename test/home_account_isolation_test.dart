import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/experience/data/experience_repository.dart';

class TestSessions extends SessionStore {
  String identity = 'account-a';
  int generation = 0;
  @override String? get memberIdentity => identity;
  @override int get memberGeneration => generation;
}
class PendingExperience extends ExperienceRepository {
  final read = Completer<MemberExperience>();
  final write = Completer<Set<String>>();
  int writes = 0;
  @override Future<MemberExperience> load() => read.future;
  @override Future<Set<String>> setFavorite(String id, bool favorite) {
    writes++;
    return write.future;
  }
}
class TestController extends JovxController {
  TestController(TestSessions sessions, PendingExperience repository)
      : super(sessions: sessions, experienceRepo: repository);
  @override bool get loggedIn => true;
}
MemberExperience experience(Set<String> favorites) => MemberExperience(
  favorites: favorites, partnerStats: const [], monthSavings: 0, monthEntries: 0,
);
void main() {
  test('late favorites read cannot cross an account boundary', () async {
    final sessions = TestSessions();
    final repo = PendingExperience();
    final controller = TestController(sessions, repo);
    final request = controller.loadExperience();
    sessions.identity = 'account-b';
    sessions.generation++;
    repo.read.complete(experience({'private-a'}));
    await request;
    expect(controller.experience, isNull);
    controller.dispose();
  });
  test('old read cannot erase a successfully saved favorite', () async {
    final repo = PendingExperience();
    final controller = TestController(TestSessions(), repo);
    final read = controller.loadExperience();
    final write = controller.toggleFavorite('partner');
    expect(await controller.toggleFavorite('partner'), isFalse);
    expect(repo.writes, 1);
    repo.write.complete({'partner'});
    expect(await write, isTrue);
    repo.read.complete(experience({}));
    await read;
    expect(controller.experience!.favorites, {'partner'});
    controller.dispose();
  });
  test('late favorite write cannot publish after disposal', () async {
    final repo = PendingExperience();
    final controller = TestController(TestSessions(), repo);
    final write = controller.toggleFavorite('partner');
    controller.dispose();
    repo.write.complete({'partner'});
    expect(await write, isFalse);
    expect(controller.experience, isNull);
  });
}
