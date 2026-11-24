import 'dart:io';

void main() {
  final home = File('lib/features/home/presentation/home_screen.dart').readAsStringSync();
  final assistantSettings = File('lib/features/personal_assistant/presentation/personal_assistant_settings_screen.dart');
  final assistantRepository = File('lib/features/personal_assistant/data/personal_assistant_repository.dart');

  assert(!home.contains('HomeV2PersonalAssistantCard('));
  assert(!home.contains("personal_assistant/data/personal_assistant_repository.dart"));
  assert(!home.contains('_loadAssistant('));
  assert(home.contains('CustomScrollView('));
  assert(home.contains('SliverSafeArea('));
  assert(!assistantSettings.existsSync());
  assert(!assistantRepository.existsSync());
}
