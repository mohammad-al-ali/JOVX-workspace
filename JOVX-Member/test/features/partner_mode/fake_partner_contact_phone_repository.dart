import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_contact_phone_repository.dart';

/// Keeps the number in memory and records what it was asked. It stores what it
/// is given, as the real server would store its normalised form.
class FakePartnerContactPhoneRepository implements PartnerContactPhoneRepository {
  FakePartnerContactPhoneRepository({this.stored});

  String? stored;

  /// Thrown by the next calls while set.
  Object? failure;

  /// When set, a call waits for it.
  Future<void>? gate;

  int loads = 0;
  final saves = <String?>[];

  @override
  Future<String?> load() async {
    loads++;
    if (gate != null) await gate;
    if (failure != null) throw failure!;
    return stored;
  }

  @override
  Future<String?> save(String? phone) async {
    saves.add(phone);
    if (gate != null) await gate;
    if (failure != null) throw failure!;
    stored = phone;
    return stored;
  }
}
