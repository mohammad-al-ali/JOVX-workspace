import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_update.dart';

/// [PostponedUpdateStore] in the app's preferences.
final class PreferencesPostponedUpdateStore implements PostponedUpdateStore {
  const PreferencesPostponedUpdateStore();

  static const _key = 'jovx_app_update_postponed_build';

  @override
  Future<int> read() async => (await SharedPreferences.getInstance()).getInt(_key) ?? 0;

  @override
  Future<void> write(int buildNumber) async => (await SharedPreferences.getInstance()).setInt(_key, buildNumber);
}
