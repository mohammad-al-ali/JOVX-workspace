import '../../features/card/data/offline_card_service.dart';
import '../location/jovx_location.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderSubscription;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/api_member_auth_repository.dart';
import '../../features/auth/domain/member_auth_repository.dart';
import '../../features/catalog/data/catalog_repository.dart';
import '../../features/partner_mode/data/api_partner_auth_repository.dart';
import '../../features/daily_rewards/domain/daily_reward_models.dart';
import '../../features/home/data/home_bootstrap_repository.dart';
import '../../features/member/data/member_repository.dart';
import '../../features/points/data/points_repository.dart';
import '../../features/member_location/data/device_member_place.dart';
import '../../features/member_location/domain/member_place.dart';
import '../../features/partners/data/spring_partner_favourites_repository.dart';
import '../../features/partners/domain/partner_favourites_repository.dart';
import '../../features/partners/presentation/partner_favourites_controller.dart';
import '../../features/savings/data/savings_repository.dart';
import '../../features/savings/domain/savings_models.dart';
import '../network/jovx_api.dart';
import '../storage/app_cache.dart';
import '../network/api_providers.dart';
import '../storage/member_session_identity.dart';
import '../storage/session_store.dart';
import '../localization/jovx_locale.dart';
import '../localization/jovx_l10n.dart';

/// [JovxApiException.code] thrown by [JovxController.acceptMemberSession] for a
/// session the Spring API did not issue (a sign-in path that is not migrated yet).
const String memberSignInUnavailableCode = 'SIGN_IN_METHOD_UNAVAILABLE';

class JovxController extends ChangeNotifier {
  JovxController({
    SessionStore? sessions,
    AppCache? cache,
    MemberRepository? memberRepo,
    HomeBootstrapRepository? homeBootstrapRepo,
    PointsRepository? pointsRepo,
    PartnerFavouritesRepository? partnerFavouritesRepo,
    SavingsRepository? savingsRepo,
    this.offlineCard,
    MemberAuthRepository? memberAuth,
    MemberPlaceStore? memberPlaces,
    this.onPartnerSignedIn,
  })  : sessions = sessions ?? SessionStore(),
        memberPlaces = memberPlaces ?? SecureMemberPlaceStore(sessions: sessions),
        cache = cache ?? AppCache(),
        memberRepo = memberRepo ?? MemberRepository(),
        homeBootstrapRepo = homeBootstrapRepo ?? HomeBootstrapRepository(),
        pointsRepo = pointsRepo ?? PointsRepository(sessions: sessions),
        savingsRepo = savingsRepo ?? SavingsRepository(sessions: sessions),
        auth = memberAuth ?? ApiMemberAuthRepository(sessions: sessions) {
    partnerFavourites = PartnerFavouritesController(
      repository: partnerFavouritesRepo ?? const SpringPartnerFavouritesRepository(),
      account: _signedInAccount,
    );
    // First listener, so the texts change before anything rebuilds with them.
    useJovxLanguage(appLanguage.code);
    languageNotifier.addListener(() => useJovxLanguage(appLanguage.code));
    SessionManager.instance.addMemberIdentityListener(_onMemberIdentityChanged);
    _partnerExpiry = appContainer.listen<int>(partnerSessionExpiredProvider, (_, __) => _onPartnerSessionEnded());
  }

  ProviderSubscription<int>? _partnerExpiry;

  final SessionStore sessions;
  final AppCache cache;

  /// The saved position this phone keeps to draw it; gone with the session.
  final MemberPlaceStore memberPlaces;
  final MemberAuthRepository auth;

  /// Runs after a partner (or employee) signs in through the shared sign-in, so the
  /// partner area ends up as after the partner's own screen (push registration).
  final Future<void> Function()? onPartnerSignedIn;
  final MemberRepository memberRepo;
  final HomeBootstrapRepository homeBootstrapRepo;
  final PointsRepository pointsRepo;
  final CatalogRepository catalogRepo = CatalogRepository();

  /// The signed-in account's favourite partners, for every heart in the app.
  /// Cleared whenever the member session ends or changes hands; the screens
  /// that draw hearts read the new account's list when they open, and Home
  /// again when the account changes under it.
  late final PartnerFavouritesController partnerFavourites;
  final SavingsRepository savingsRepo;

  /// Offline card codes. Null where they are not available (web, tests).
  final OfflineCardService? offlineCard;

  bool initializing = true;
  bool busy = false;
  bool guest = false;
  bool memberRefreshing = false;
  // Only the account-loading UI consumes these diagnostics. Never store tokens
  // or raw server responses in them.
  String memberLoadError = '';
  String memberLoadErrorCode = '';
  bool catalogLoading = false;
  bool onboardingCompleted = false;
  // Dormant compatibility state for legacy assistant payloads. No active UI route.
  String personalAssistantKey = 'abu_watan';
  bool personalAssistantChosen = false;

  final ValueNotifier<JovxAppLanguage> languageNotifier =
      ValueNotifier<JovxAppLanguage>(JovxAppLanguage.ar);

  // Root routing (splash / onboarding / login / member shell) only depends on
  // a tiny subset of controller state. Keeping a dedicated revision notifier
  // prevents every catalog/member/location refresh from rebuilding MaterialApp
  // and the whole shell tree.
  final ValueNotifier<int> appGateNotifier = ValueNotifier<int>(0);

  String error = '';
  String catalogError = '';

  MemberSnapshot? member;
  DailyRewardStatus? dailyRewardStatus;
  PublicCatalog? catalog;
  SavingsSnapshot? savingsSnapshot;
  bool savingsRefreshing = false;
  String savingsError = '';
  int? _authoritativePointsBalance;
  int _pointsRefreshEpoch = 0;

  // Local-only discovery coordinates. They are never persisted or sent
  // to Supabase; screens use them only for on-device distance sorting.
  bool rememberLocalLocation = false;
  double? userLatitude;
  double? userLongitude;

  bool _memberSessionAvailable = false;
  bool _signingOut = false;

  /// Set when sign-out could not delete the stored member session; the next
  /// start deletes it before anything reads it.
  static const _signedOutPendingKey = 'jovx_member_signed_out_pending_v1';
  bool _signedOutPending = false;

  Future<void> Function()? beforeMemberLogout;

  Future<void>? _memberRefreshInFlight;
  int? _memberRefreshInFlightEpoch;
  int _memberLoadEpoch = 0;
  bool _disposed = false;
  Future<PublicCatalog?>? _catalogLoadInFlight;
  DateTime? _catalogLastFetchedAt;

  static const Duration _catalogFreshness = Duration(minutes: 10);
  Future<SavingsSnapshot?>? _savingsRefreshInFlight;
  DateTime? _savingsLastFetchedAt;

  static const Duration _savingsFreshness = Duration(minutes: 2);

  bool get loggedIn => _memberSessionAvailable;

  /// A partner (or a partner's employee) is signed in on this phone. The partner area
  /// opens instead of the member area, and the phone's own security guards it the same way.
  bool get partnerLoggedIn => _partnerSessionAvailable;
  bool _partnerSessionAvailable = false;

  /// Who the favourites belong to: the signed-in account, null for a guest or
  /// when nobody is signed in.
  String? _signedInAccount() =>
      loggedIn ? (sessions.memberIdentity ?? '') : null;

  /// The signed-in account is a family account (role `FAMILY_MEMBER`), not the
  /// card holder: routes the server keeps for card holders are not offered.
  bool get isFamilyAccount =>
      loggedIn && (isFamilyMemberSession(sessions.currentMember) || member?.isFamily == true);
  JovxAppLanguage get appLanguage => languageNotifier.value;

  /// A card holder's wallet balance. A family account never sees the holder's balance: its figure is the
  /// points its own purchases produced (the server's `pointsEarned`, read with the profile).
  int get pointsBalance =>
      isFamilyAccount ? (member?.points ?? 0) : (_authoritativePointsBalance ?? member?.points ?? 0);

  int get personalSavings =>
      savingsSnapshot?.personalSavings ?? member?.savings ?? 0;

  int get familySavings =>
      savingsSnapshot?.familyTotalSavings ?? member?.savings ?? 0;

  /// Primary members see the shared wallet total; family members see only
  /// their own contribution. Home's family hero intentionally uses
  /// [familySavings] instead.
  int get memberSavings => isFamilyAccount ? personalSavings : familySavings;

  int? get householdSize => savingsSnapshot?.householdSize;

  void acceptAuthoritativePointsBalance(int balance) {
    if (isFamilyAccount || balance < 0 || _authoritativePointsBalance == balance) return;
    _authoritativePointsBalance = balance;
    notifyListeners();
  }


  /// Fetch the wallet total after a reward; never infer it by adding locally.
  Future<void> refreshPointsBalance() async {
    if (!loggedIn) return;
    // A family account's points come with its profile, never from the holder's wallet.
    if (isFamilyAccount) return refreshMember();
    final identity = sessions.memberIdentity;
    final generation = sessions.memberGeneration;
    final request = ++_pointsRefreshEpoch;
    try {
      final balance = await pointsRepo.balance().timeout(const Duration(seconds: 15));
      if (_disposed || !loggedIn || request != _pointsRefreshEpoch ||
          sessions.memberIdentity != identity || sessions.memberGeneration != generation) return;
      acceptAuthoritativePointsBalance(balance);
    } catch (_) {
      // Preserve the last confirmed balance. Pull-to-refresh retries the request.
    }
  }

  void _notifyAppGate() {
    appGateNotifier.value = appGateNotifier.value + 1;
  }

  bool get hasLocalLocation =>
      userLatitude != null && userLongitude != null;

  void setLocalLocation(double latitude, double longitude) {
    if (!validCoordinates(latitude, longitude)) return;
    userLatitude = latitude;
    userLongitude = longitude;
    notifyListeners();
  }

  Future<void> saveLocalLocation(
    double latitude,
    double longitude, {
    required bool remember,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    if (remember) {
      await preferences.setString(
        'jovx_saved_discovery_location_v1', '$latitude,$longitude',
      );
    } else {
      await preferences.remove('jovx_saved_discovery_location_v1');
    }
    rememberLocalLocation = remember;
    setLocalLocation(latitude, longitude);
  }

  Future<void> forgetLocalLocation() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('jovx_saved_discovery_location_v1');
    rememberLocalLocation = false;
    userLatitude = null;
    userLongitude = null;
    notifyListeners();
  }

  Future<void> boot() async {
    _invalidateMemberLoad();
    initializing = true;
    notifyListeners();

    // Start every local read together. None of these operations depends on
    // another, so serializing SharedPreferences -> secure session -> caches
    // only extends the splash without adding correctness.
    final preferencesFuture = SharedPreferences.getInstance();
    final sessionFuture = sessions.readMember();
    final memberCacheFuture = cache.loadMember();
    final catalogCacheFuture = cache.loadCatalog();
    final catalogSavedAtFuture = cache.loadCatalogSavedAt();

    SharedPreferences? preferences;
    var roleIsolationValidated = false;
    var signedOutPending = false;
    try {
      preferences = await preferencesFuture;
      signedOutPending = preferences.getBool(_signedOutPendingKey) ?? false;
      final savedLocation = preferences.getString('jovx_saved_discovery_location_v1');
      final coordinates = savedLocation?.split(',');
      if (coordinates != null && coordinates.length == 2) {
        final lat = double.tryParse(coordinates[0]);
        final lng = double.tryParse(coordinates[1]);
        if (lat != null && lng != null && lat.isFinite && lng.isFinite &&
            lat.abs() <= 90 && lng.abs() <= 180) {
          userLatitude = lat;
          userLongitude = lng;
          rememberLocalLocation = true;
        }
      }

      // Arabic until the member picks a language in the app; the phone's own
      // language is not used (owner decision 2026-12-06).
      final savedLanguage = preferences.getString('jovx_app_language');
      final language = JovxLanguageCodec.fromCode(savedLanguage ?? 'ar');
      // A language picked before it was withdrawn falls back to Arabic; the choice stays saved.
      languageNotifier.value = jovxOfferedLanguages.contains(language) ? language : JovxAppLanguage.ar;
      onboardingCompleted =
          preferences.getBool('jovx_onboarding_completed_v1') ?? false;
      final savedAssistant = preferences.getString('jovx_personal_assistant_v1');
      if (savedAssistant == 'nasef' || savedAssistant == 'abu_watan') {
        personalAssistantKey = savedAssistant!;
        personalAssistantChosen = true;
      }
      roleIsolationValidated =
          preferences.getBool('jovx_member_role_isolation_v1') ?? false;
    } catch (_) {
      // Entry preferences are convenience state only. A storage failure must
      // never invalidate a secure member session or block the app boot.
    }

    var droppedLegacySession = false;
    try {
      // The user signed out but the stored session could not be deleted then.
      // Delete it before it is used; whatever happens, this run is signed out.
      // The marker goes only once the delete succeeded.
      if (signedOutPending) {
        try {
          await Future.wait([
            sessions.clearMember(),
            cache.clearMember(),
          ]);
          await preferences?.remove(_signedOutPendingKey);
        } catch (_) {
          // Still on disk: keep the marker and try again on the next start.
          _signedOutPending = true;
        }
      }

      final storedSession = await sessionFuture;
      var session = signedOutPending ? null : storedSession;
      final storedMember = await memberCacheFuture;
      var cachedMember = signedOutPending ? null : storedMember;
      final cachedCatalog = await catalogCacheFuture;
      final cachedCatalogSavedAt = await catalogSavedAtFuture;

      // A session stored by a version that signed in with Supabase is not a
      // Spring session. Drop it here, once, locally: it is never sent to the
      // Spring server, and the user is told to sign in again.
      if (session != null && !isSpringMemberSession(session)) {
        await Future.wait([
          sessions.clearMember(),
          cache.clearMember(),
        ]);
        session = null;
        cachedMember = null;
        droppedLegacySession = true;
      }

      // v0.16.68 one-time quarantine for sessions created before strict role
      // isolation existed. Validate an already-saved member session once. A
      // temporary network failure keeps the session and retries on next boot;
      // only a successful response proving there is no membership clears it.
      if (session != null && !roleIsolationValidated) {
        try {
          final verifiedMember = await memberRepo.me().timeout(
            const Duration(seconds: 12),
          );
          if (verifiedMember.memberNumber.trim().isEmpty) {
            await Future.wait([
              sessions.clearMember(),
              cache.clearMember(),
            ]);
            session = null;
            cachedMember = null;
          } else {
            cachedMember = verifiedMember;
            unawaited(cache.saveMember(verifiedMember));
          }
          roleIsolationValidated = true;
          if (preferences != null) {
            await preferences.setBool('jovx_member_role_isolation_v1', true);
          }
        } catch (_) {
          // Never destroy a valid member session because of a transient
          // network/backend problem. Validation remains pending for next boot.
        }
      } else if (session == null && !roleIsolationValidated) {
        roleIsolationValidated = true;
        if (preferences != null) {
          unawaited(
            preferences.setBool('jovx_member_role_isolation_v1', true),
          );
        }
      }

      // The validation above can end the session (the server refused to refresh
      // it and the token store cleared it). Trust the store, not the local copy.
      if (session != null) session = await sessions.readMember();

      _memberSessionAvailable = session != null;
      if (!_memberSessionAvailable && !signedOutPending) {
        // No card holder here: a partner signed in on this phone comes back the same way.
        // A session left by a build that used the old server is not used; the partner
        // sign-in screen drops it.
        try {
          final partner = await sessions.readPartner();
          _partnerSessionAvailable = partner != null && isSpringSession(partner);
        } catch (_) {
          _partnerSessionAvailable = false;
        }
      }
      if (_memberSessionAvailable && !onboardingCompleted) {
        // Existing signed-in members should never be interrupted by a newly
        // introduced onboarding flow after an app update.
        onboardingCompleted = true;
        if (preferences != null) {
          unawaited(
            preferences.setBool('jovx_onboarding_completed_v1', true),
          );
        }
      }
      if (_partnerSessionAvailable && !onboardingCompleted) {
        // A partner who signed in never sees the onboarding again either.
        onboardingCompleted = true;
        if (preferences != null) {
          unawaited(preferences.setBool('jovx_onboarding_completed_v1', true));
        }
      }
      member = _memberSessionAvailable ? cachedMember : null;
      catalog = cachedCatalog;
      _catalogLastFetchedAt =
          cachedCatalog == null ? null : cachedCatalogSavedAt;

      if (!_memberSessionAvailable && cachedMember != null) {
        unawaited(cache.clearMember());
      }
      if (droppedLegacySession) error = JovxEntryStrings(appLanguage).sessionExpired;
    } catch (_) {
      _memberSessionAvailable = false;
      member = null;
    } finally {
      initializing = false;
      _notifyAppGate();
      notifyListeners();
    }

    // Progressive startup: missing data is fetched early, while existing
    // cached content gets a longer SWR window so Home can paint and scroll
    // before network refreshes compete for CPU/radio time.
    final catalogRefreshDelay = catalog == null
        ? const Duration(milliseconds: 300)
        : const Duration(milliseconds: 1200);
    unawaited(
      Future<void>.delayed(
        catalogRefreshDelay,
        () async {
          await loadCatalog();
        },
      ),
    );

    if (_memberSessionAvailable) {
      final refreshDelay = member == null
          ? const Duration(milliseconds: 120)
          : const Duration(milliseconds: 800);
      unawaited(
        Future<void>.delayed(
          refreshDelay,
          refreshMember,
        ),
      );
    }
  }

  Future<PublicCatalog?> loadCatalog({bool force = false}) async {
    if (!force && _catalogIsFresh) return catalog;

    final inFlight = _catalogLoadInFlight;
    if (inFlight != null) return inFlight;

    final future = _loadCatalogNow();
    _catalogLoadInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_catalogLoadInFlight, future)) {
        _catalogLoadInFlight = null;
      }
    }
  }

  bool get _catalogIsFresh {
    final fetchedAt = _catalogLastFetchedAt;
    if (catalog == null || fetchedAt == null) return false;

    final age = DateTime.now().difference(fetchedAt);
    return !age.isNegative && age < _catalogFreshness;
  }

  Future<PublicCatalog?> _loadCatalogNow() async {
    catalogLoading = true;
    catalogError = '';
    notifyListeners();

    try {
      final fresh = await catalogRepo.load();
      catalog = fresh;
      _catalogLastFetchedAt = DateTime.now();
      catalogError = '';
      unawaited(cache.saveCatalog(fresh));
      return fresh;
    } catch (_) {
      catalogError =
          jovxL10n.catalogLoadFailed;
      return catalog;
    } finally {
      catalogLoading = false;
      notifyListeners();
    }
  }

  Future<void> setAppLanguage(JovxAppLanguage language) async {
    if (languageNotifier.value == language) return;
    languageNotifier.value = language;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('jovx_app_language', language.code);
    } catch (_) {
      // Keep the in-memory choice even if preference storage is unavailable.
    }
  }

  /// Legacy compatibility only. The assistant selection UI is no longer exposed.
  Future<void> setPersonalAssistant(String key) async {
    if (key != 'nasef' && key != 'abu_watan') return;
    personalAssistantKey = key;
    personalAssistantChosen = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('jovx_personal_assistant_v1', key);
    } catch (_) {}
  }

  Future<void> completeOnboarding() async {
    if (onboardingCompleted) return;
    onboardingCompleted = true;
    _notifyAppGate();
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('jovx_onboarding_completed_v1', true);
    } catch (_) {
      // Onboarding must remain non-blocking if preference storage fails.
    }
  }

  /// Makes [session] the member session. Throws a [JovxApiException] with
  /// [memberSignInUnavailableCode], storing nothing and changing nothing, when
  /// the Spring API did not issue it: the app could not use such a session.
  Future<void> acceptMemberSession(StoredSession session) async {
    if (!isSpringMemberSession(session)) {
      throw JovxApiException(memberSignInUnavailableCode);
    }
    final sessionGeneration = sessions.memberGeneration;
    await sessions.writeMember(
      session,
      expectedGeneration: sessionGeneration,
    );
    if (sessions.memberGeneration != sessionGeneration ||
        sessions.currentMember?.accessToken != session.accessToken) {
      throw StateError('SESSION_CHANGED');
    }
    _invalidateMemberLoad();
    _memberSessionAvailable = true;
    member = null;
    dailyRewardStatus = null;
    savingsSnapshot = null;
    savingsError = '';
    _savingsLastFetchedAt = null;
    _authoritativePointsBalance = null;
    guest = false;
    error = '';
    _notifyAppGate();
    notifyListeners();

    unawaited(cache.clearMember());
    // A new sign-in ends the earlier enrolment; the refresh enrols again.
    await offlineCard?.wipe();
    unawaited(refreshMember());
    if (_signedOutPending) await _forgetSignedOutPending();
  }

  /// A new member session replaces the one a failed sign-out left on disk, so
  /// the next start must not delete it.
  Future<void> _forgetSignedOutPending() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_signedOutPendingKey);
      _signedOutPending = false;
    } catch (_) {
      // Worst case the next start signs the user out once more.
    }
  }

  Future<bool> _clearedMemberSession() async {
    try {
      await sessions.clearMember();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> login(String id, String pin) =>
      _signIn(() => auth.login(identifier: id, pin: pin), family: false);

  /// Signs the holder of a scanned printed card in with the PIN.
  Future<bool> cardLogin(String cardCode, String pin) => _signIn(
    () => auth.cardLogin(cardCode: cardCode, pin: pin),
    family: false,
    card: true,
  );

  /// Ends the partner session (the account's own sign-out already ended it on the
  /// server) and returns to sign-in.
  Future<void> logoutPartner() => logout();

  /// Signs a family account in with its phone and PIN. The same member area
  /// opens; its profile comes from the family account's own route.
  Future<bool> familyLogin(String phone, String pin) =>
      _signIn(() async {
        await auth.familyLogin(phone: phone, pin: pin);
        return SignedInAccount.member;
      }, family: true);

  /// A partner session was stored by the partner's own sign-in screen: the partner area
  /// opens as after the shared sign-in, and ends with the session the same way.
  void openPartnerArea() {
    _partnerSessionAvailable = true;
    guest = false;
    _notifyAppGate();
    notifyListeners();
    if (_signedOutPending) unawaited(_forgetSignedOutPending());
  }

  Future<bool> _signIn(
    Future<SignedInAccount> Function() signIn, {
    required bool family,
    bool card = false,
  }) async {
    busy = true;
    error = '';
    notifyListeners();

    try {
      final account = await signIn();
      if (account == SignedInAccount.partner) {
        // A partner's session is stored in its own slot; the member area stays closed.
        _partnerSessionAvailable = true;
        guest = false;
        _notifyAppGate();
        notifyListeners();
        final partnerSignedIn = onPartnerSignedIn;
        if (partnerSignedIn != null) {
          unawaited(partnerSignedIn().catchError((Object _) {}));
        }
        if (_signedOutPending) await _forgetSignedOutPending();
        return true;
      }
      _invalidateMemberLoad();
      _memberSessionAvailable = true;
      member = null;
      dailyRewardStatus = null;
      savingsSnapshot = null;
      savingsError = '';
      _savingsLastFetchedAt = null;
      _authoritativePointsBalance = null;
      guest = false;
      _notifyAppGate();
      notifyListeners();

      unawaited(cache.clearMember());
      unawaited(refreshMember());
      if (_signedOutPending) await _forgetSignedOutPending();
      return true;
    } on LoginFailure catch (failure) {
      error = _loginFailureMessage(failure, family: family, card: card);
      return false;
    } catch (_) {
      error = JovxEntryStrings(appLanguage).loginError;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String _loginFailureMessage(LoginFailure failure, {required bool family, required bool card}) {
    final text = JovxEntryStrings(appLanguage);
    final wait = failure.retryAfter;
    final minutes = wait == null ? null : (wait.inSeconds / 60).ceil();
    return switch (failure.reason) {
      LoginFailureReason.invalidCredentials => card
          ? text.cardLoginInvalidPin
          : family
          ? text.familyLoginInvalidCredentials
          : text.loginInvalidCredentials,
      LoginFailureReason.cardSuspended => text.cardLoginSuspended,
      LoginFailureReason.locked => text.loginLocked(minutes),
      LoginFailureReason.rateLimited => text.loginRateLimited(minutes),
      LoginFailureReason.notAMember => text.loginNotAMember,
      LoginFailureReason.notAFamilyAccount => text.loginNotAFamilyAccount,
      LoginFailureReason.network => text.loginNetwork,
      LoginFailureReason.sessionChanged ||
      LoginFailureReason.unknown =>
        text.loginTryAgain,
    };
  }

  /// The stored member session disappeared outside [logout]: the server refused
  /// to refresh it. Return to sign-in instead of showing a broken account.
  void _onMemberIdentityChanged() {
    if (_disposed || _signingOut || !_memberSessionAvailable) return;
    if (sessions.currentMember != null) return;
    _invalidateMemberLoad();
    _memberSessionAvailable = false;
    member = null;
    dailyRewardStatus = null;
    savingsSnapshot = null;
    savingsError = '';
    _savingsLastFetchedAt = null;
    _authoritativePointsBalance = null;
    guest = false;
    error = JovxEntryStrings(appLanguage).sessionExpired;
    unawaited(cache.clearMember());
    unawaited(_forgetPlace());
    unawaited(offlineCard?.wipe());
    _notifyAppGate();
    notifyListeners();
  }

  /// The server refused to refresh the partner's session: return to sign-in.
  void _onPartnerSessionEnded() {
    if (_disposed || _signingOut || !_partnerSessionAvailable) return;
    _partnerSessionAvailable = false;
    error = JovxEntryStrings(appLanguage).sessionExpired;
    unawaited(sessions.clearPartner());
    _notifyAppGate();
    notifyListeners();
  }

  Future<void> _forgetPlace() async {
    try {
      await memberPlaces.clear();
    } catch (_) {
      // The record names its owner, so no other account reads it.
    }
  }

  void continueAsGuest() {
    guest = true;
    error = '';
    _notifyAppGate();
    notifyListeners();
  }

  void leaveGuest() {
    if (!guest) return;
    guest = false;
    error = '';
    _notifyAppGate();
    notifyListeners();
  }

  Future<void> logout() async {
    // Invalidate in-flight account reads before asynchronous logout work.
    _invalidateMemberLoad();
    _signingOut = true;
    try {
      await beforeMemberLogout?.call().timeout(const Duration(seconds: 2));
    } catch (_) {}
    try {
      // End the server session while the refresh token is still stored.
      // No retry after this timeout: the session then ends at its server deadline.
      await auth.logout().timeout(const Duration(seconds: 3));
    } catch (_) {}
    try {
      // A member session left on disk would sign the user back in on the next
      // start. Retry the delete once; if it still fails, leave a marker so the
      // next start deletes the session before reading it.
      if (!await _clearedMemberSession() && !await _clearedMemberSession()) {
        _signedOutPending = true;
        try {
          final preferences = await SharedPreferences.getInstance();
          await preferences.setBool(_signedOutPendingKey, true);
        } catch (_) {}
      }
      try {
        await Future.wait([
          _endPartnerSession(),
          cache.clearMember(),
          memberPlaces.clear(),
          if (offlineCard != null) offlineCard!.wipe(),
        ]);
      } catch (_) {}
    } finally {
      // Signed out in memory whatever local storage did; never rethrown, the
      // caller always proceeds to sign-in.
      _signingOut = false;
      _memberSessionAvailable = false;
      _partnerSessionAvailable = false;
      member = null;
      dailyRewardStatus = null;
      savingsSnapshot = null;
      savingsError = '';
      _savingsLastFetchedAt = null;
      _authoritativePointsBalance = null;
      partnerFavourites.clear();
      guest = false;
      error = '';
      _notifyAppGate();
      notifyListeners();
    }
  }

  /// A partner signed in on this phone ends with the member: its Spring session is
  /// revoked on the server (best effort) and removed from the device.
  Future<void> _endPartnerSession() async {
    try {
      await ApiPartnerAuthRepository(sessions: sessions).logout().timeout(const Duration(seconds: 3));
    } catch (_) {}
    await sessions.clearPartner();
  }

  bool get _savingsIsFresh {
    final fetchedAt = _savingsLastFetchedAt;
    if (savingsSnapshot == null || fetchedAt == null) return false;
    final age = DateTime.now().difference(fetchedAt);
    return !age.isNegative && age < _savingsFreshness;
  }

  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async {
    if (!_memberSessionAvailable) return null;
    if (!force && _savingsIsFresh) return savingsSnapshot;

    final inFlight = _savingsRefreshInFlight;
    if (inFlight != null) return inFlight;

    final future = _refreshSavingsNow();
    _savingsRefreshInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_savingsRefreshInFlight, future)) {
        _savingsRefreshInFlight = null;
      }
    }
  }

  bool _sameAccount(int epoch, String? identity, int generation) =>
      !_disposed && loggedIn && epoch == _memberLoadEpoch &&
      sessions.memberIdentity == identity && sessions.memberGeneration == generation;

  Future<SavingsSnapshot?> _refreshSavingsNow() async {
    final epoch = _memberLoadEpoch;
    final identity = sessions.memberIdentity;
    final generation = sessions.memberGeneration;
    savingsRefreshing = true;
    savingsError = '';
    try {
      final fresh = await savingsRepo.load().timeout(const Duration(seconds: 15));
      if (!_sameAccount(epoch, identity, generation)) return null;
      savingsSnapshot = fresh;
      _savingsLastFetchedAt = DateTime.now();
      savingsError = '';
      notifyListeners();
      return fresh;
    } catch (_) {
      if (!_sameAccount(epoch, identity, generation)) return null;
      savingsError = jovxL10n.savingsHistoryUpdateFailed;
      notifyListeners();
      return savingsSnapshot;
    } finally {
      if (_sameAccount(epoch, identity, generation)) {
        savingsRefreshing = false;
        notifyListeners();
      }
    }
  }

  void _invalidateMemberLoad() {
    _memberLoadEpoch++;
    _pointsRefreshEpoch++;
    _savingsRefreshInFlight = null;
    partnerFavourites.clear();
    savingsRefreshing = false;
    memberRefreshing = false;
    memberLoadError = '';
    memberLoadErrorCode = '';
  }

  String _memberFailureCode(Object error) {
    if (error is TimeoutException) return 'MEMBER_LOAD_TIMEOUT';
    if (error is! JovxApiException) return 'MEMBER_LOAD_FAILED';
    final code = error.code.toUpperCase();
    return RegExp(r'^[A-Z0-9_]{1,64}$').hasMatch(code)
        ? code
        : 'MEMBER_LOAD_FAILED';
  }

  String _memberFailureMessage(String code) {
    if (code == 'AUTH_REQUIRED' ||
        code == 'SESSION_CHANGED' ||
        code == 'SESSION_REFRESH_FAILED' ||
        code == 'HTTP_401' ||
        code == 'HTTP_403') {
      return jovxL10n.memberSessionCheckFailed;
    }
    if (code == 'NETWORK_TIMEOUT' ||
        code == 'MEMBER_LOAD_TIMEOUT' ||
        code == 'NETWORK_ERROR') {
      return jovxL10n.memberAccountFetchOffline;
    }
    return jovxL10n.memberAccountLoadFailed;
  }

  Future<void> refreshMember() async {
    if (!_memberSessionAvailable) return;
    final epoch = _memberLoadEpoch;
    final inFlight = _memberRefreshInFlight;
    if (inFlight != null && _memberRefreshInFlightEpoch == epoch) {
      return inFlight;
    }

    // The app is talking to the server (start, sign-in, pull to refresh):
    // renew the offline card enrolment too.
    unawaited(offlineCard?.sync());
    final future = _refreshMemberNow(epoch);
    _memberRefreshInFlight = future;
    _memberRefreshInFlightEpoch = epoch;
    try {
      await future;
    } finally {
      if (identical(_memberRefreshInFlight, future)) {
        _memberRefreshInFlight = null;
        _memberRefreshInFlightEpoch = null;
      }
    }
  }

  Future<void> _refreshMemberNow(int epoch) async {
    final generation = sessions.memberGeneration;
    final identity = sessions.memberIdentity;
    bool isCurrent() =>
        !_disposed && epoch == _memberLoadEpoch &&
        _memberSessionAvailable &&
        sessions.memberGeneration == generation &&
        sessions.memberIdentity == identity;

    memberRefreshing = true;
    memberLoadError = '';
    memberLoadErrorCode = '';
    notifyListeners();

    try {
      // All network work returns local data. A timed-out request cannot later
      // publish a stale snapshot, even if its underlying HTTP call completes.
      Future<({MemberSnapshot member, DailyRewardStatus? dailyReward})> load() async {
        try {
          final bootstrap = await homeBootstrapRepo.load().timeout(
            const Duration(seconds: 12),
          );
          return (member: bootstrap.member, dailyReward: bootstrap.dailyReward);
        } catch (_) {
          // Preserve the existing member-me fallback and its authentication
          // behavior. No extra endpoint or backend contract is introduced.
          final fresh = await memberRepo.me().timeout(
            const Duration(seconds: 12),
          );
          return (member: fresh, dailyReward: null);
        }
      }

      final result = await load().timeout(const Duration(seconds: 25));
      if (!isCurrent()) return;
      member = result.member;
      if (result.dailyReward != null) dailyRewardStatus = result.dailyReward;
      unawaited(cache.saveMember(result.member));
    } catch (error) {
      if (!isCurrent()) return;
      // Keep the last valid snapshot and the session. A recoverable loading
      // failure is not evidence that the membership should be invalidated.
      memberLoadErrorCode = _memberFailureCode(error);
      memberLoadError = _memberFailureMessage(memberLoadErrorCode);
    } finally {
      if (isCurrent()) {
        memberRefreshing = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    SessionManager.instance.removeMemberIdentityListener(_onMemberIdentityChanged);
    _partnerExpiry?.close();
    _invalidateMemberLoad();
    partnerFavourites.dispose();
    languageNotifier.dispose();
    appGateNotifier.dispose();
    super.dispose();
  }
}
