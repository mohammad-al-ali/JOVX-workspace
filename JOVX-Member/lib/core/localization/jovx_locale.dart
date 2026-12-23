import 'package:flutter/material.dart';

enum JovxAppLanguage { ar, ku, en }

extension JovxAppLanguageX on JovxAppLanguage {
  String get code => switch (this) {
        JovxAppLanguage.ar => 'ar',
        JovxAppLanguage.ku => 'ku',
        JovxAppLanguage.en => 'en',
      };

  String get selectorLabel => switch (this) {
        JovxAppLanguage.ar => 'عربي',
        JovxAppLanguage.ku => 'Kurdî',
        JovxAppLanguage.en => 'English',
      };

  TextDirection get textDirection =>
      this == JovxAppLanguage.ar ? TextDirection.rtl : TextDirection.ltr;

  /// Flutter Material does not ship built-in Kurdish Material localizations.
  /// Entry copy is localized by JOVX, while Material chrome safely uses
  /// English for Kurdish until a reviewed custom Material delegate is added.
  Locale get materialLocale =>
      this == JovxAppLanguage.ar ? const Locale('ar') : const Locale('en');
}

abstract final class JovxLanguageCodec {
  static JovxAppLanguage fromCode(String? code) => switch (code) {
        'ku' => JovxAppLanguage.ku,
        'en' => JovxAppLanguage.en,
        _ => JovxAppLanguage.ar,
      };
}

class JovxEntryStrings {
  final JovxAppLanguage language;
  const JovxEntryStrings(this.language);

  String _pick({required String ar, required String ku, required String en}) =>
      switch (language) {
        JovxAppLanguage.ar => ar,
        JovxAppLanguage.ku => ku,
        JovxAppLanguage.en => en,
      };

  // In-app update prompt. Kurdish uses the English text until a reviewed translation exists.
  String get updateAvailableTitle => _pick(ar: 'يتوفر تحديث جديد', ku: 'An update is available', en: 'An update is available');
  String get updateRequiredTitle => _pick(ar: 'تحديث مطلوب', ku: 'Update required', en: 'Update required');
  String get updateRequiredBody => _pick(
        ar: 'هذه النسخة لم تعد مدعومة. حدّث التطبيق للمتابعة.',
        ku: 'This version is no longer supported. Update the app to continue.',
        en: 'This version is no longer supported. Update the app to continue.',
      );
  /// A version number kept left to right inside right-to-left text, so
  /// `1.2.3+2004` is not shown back to front.
  String _leftToRight(String value) => '\u2066$value\u2069';

  String updateVersionLine(String version, int megabytes) => _pick(
        ar: 'الإصدار ${_leftToRight(version)} · $megabytes ميغابايت',
        ku: 'Version $version · $megabytes MB',
        en: 'Version $version · $megabytes MB',
      );
  // The update page. Kurdish uses the English text until a reviewed translation exists.
  String get updatePageTitle => _pick(ar: 'تحديث التطبيق', ku: 'App update', en: 'App update');
  String updateInstalledVersion(String version) =>
      _pick(ar: 'الإصدار ${_leftToRight(version)}', ku: 'Version $version', en: 'Version $version');
  String get updateChecking => _pick(ar: 'جارٍ التحقق…', ku: 'Checking…', en: 'Checking…');
  String get updateUpToDate => _pick(ar: 'تطبيقك محدّث', ku: 'Your app is up to date', en: 'Your app is up to date');
  String get updateCheckAgain => _pick(ar: 'التحقق من جديد', ku: 'Check again', en: 'Check again');
  String get updateCheckFailed => _pick(
        ar: 'تعذر التحقق من التحديثات',
        ku: 'Could not check for updates',
        en: 'Could not check for updates',
      );
  String get updateDownloadingTitle =>
      _pick(ar: 'جارٍ تنزيل التحديث', ku: 'Downloading the update', en: 'Downloading the update');
  String updateRequiredAfter(DateTime date) {
    String two(int part) => part.toString().padLeft(2, '0');
    final day = '${two(date.day)}/${two(date.month)}/${date.year}';
    return _pick(ar: 'إجباري بعد $day', ku: 'Required after $day', en: 'Required after $day');
  }

  String get updateNow => _pick(ar: 'تحديث الآن', ku: 'Update now', en: 'Update now');
  String get updateLater => _pick(ar: 'لاحقاً', ku: 'Later', en: 'Later');
  String get updateRetry => _pick(ar: 'إعادة المحاولة', ku: 'Try again', en: 'Try again');
  String get updateOpenInBrowser =>
      _pick(ar: 'تنزيل من المتصفح', ku: 'Download in browser', en: 'Download in browser');
  String get updateResume => _pick(ar: 'متابعة التنزيل', ku: 'Continue download', en: 'Continue download');
  String updateDownloaded(int percent, int done, int total) => _pick(
        ar: 'تم تنزيل $done من $total ميغابايت ($percent%)',
        ku: 'Downloaded $done of $total MB ($percent%)',
        en: 'Downloaded $done of $total MB ($percent%)',
      );
  String get updateDownloadHint => _pick(
        ar: 'إذا ضعف الاتصال أو انقطع، يُستكمل التنزيل من حيث توقف.',
        ku: 'If the connection weakens or drops, the download continues from where it stopped.',
        en: 'If the connection weakens or drops, the download continues from where it stopped.',
      );
  String updateKept(int done, int total) => _pick(
        ar: 'تم حفظ $done من $total ميغابايت، والمتابعة تبدأ من حيث توقف التنزيل.',
        ku: '$done of $total MB are saved. The download continues from where it stopped.',
        en: '$done of $total MB are saved. The download continues from where it stopped.',
      );
  String get updateInstallHint => _pick(
        ar: 'اكتمل التنزيل. أكمل التثبيت من نافذة النظام.',
        ku: 'Download complete. Finish the installation in the system dialog.',
        en: 'Download complete. Finish the installation in the system dialog.',
      );
  String get updateFailedNetwork => _pick(
        ar: 'تعذر تنزيل التحديث. تحقق من الإنترنت وحاول مجدداً.',
        ku: 'The update could not be downloaded. Check your connection and try again.',
        en: 'The update could not be downloaded. Check your connection and try again.',
      );
  String get updateFailedIntegrity => _pick(
        ar: 'الملف الذي تم تنزيله غير سليم ولم يُثبَّت. حاول مجدداً.',
        ku: 'The downloaded file was damaged and was not installed. Try again.',
        en: 'The downloaded file was damaged and was not installed. Try again.',
      );
  String get updateCancel => _pick(ar: 'إيقاف التنزيل', ku: 'Stop download', en: 'Stop download');
  String get updateFailedTimeout => _pick(
        ar: 'توقف التنزيل لأن الاتصال بطيء جداً أو انقطع. حاول مجدداً على شبكة أقوى.',
        ku: 'The download stopped because the connection was too slow or dropped. Try again on a stronger network.',
        en: 'The download stopped because the connection was too slow or dropped. Try again on a stronger network.',
      );
  String get updateFailedOffline => _pick(
        ar: 'لا يوجد اتصال بالإنترنت. اتصل بالإنترنت ثم حاول مجدداً.',
        ku: 'There is no internet connection. Connect, then try again.',
        en: 'There is no internet connection. Connect, then try again.',
      );
  String get updateFailedTooLarge => _pick(
        ar: 'الملف أكبر من حجم التحديث المعلن، فأوقفنا التنزيل. حاول لاحقاً.',
        ku: 'The file is larger than the announced update, so the download was stopped. Try later.',
        en: 'The file is larger than the announced update, so the download was stopped. Try later.',
      );
  String get updateFailedStorage => _pick(
        ar: 'لا توجد مساحة كافية على الهاتف. احذف بعض الملفات ثم حاول مجدداً.',
        ku: 'There is not enough storage on the phone. Free some space, then try again.',
        en: 'There is not enough storage on the phone. Free some space, then try again.',
      );
  String get updateFailedInstall => _pick(
        ar: 'تعذر فتح مثبّت التطبيقات. اسمح بتثبيت التطبيقات من JOVX ثم حاول مجدداً.',
        ku: 'The installer could not be opened. Allow JOVX to install apps, then try again.',
        en: 'The installer could not be opened. Allow JOVX to install apps, then try again.',
      );

  String get onboardingOneTitle => _pick(
        ar: 'خصومات مدينتك… كلها في مكان واحد.',
        ku: 'Tenzîlatên bajarê te… hemû li yek cih.',
        en: 'Your city’s discounts. All in one place.',
      );

  String get onboardingOneBody => _pick(
        ar: 'مطاعم وكافيهات ومراكز طبية ومتاجر قريبة منك… واستفادة يومية من عضويتك مع شركاء JOVX.',
        ku: 'Xwaringeh, kafe, navendên tenduristiyê û dikanên nêzîk bibîne… û her roj ji endamtiya xwe ya JOVX sûd werbigire.',
        en: 'Discover nearby restaurants, cafés, medical centers and shops—and get daily value from your JOVX membership.',
      );

  String get onboardingTwoTitle => _pick(
        ar: 'اختَر شريكك في JOVX',
        ku: 'Hevkarê xwe di JOVX de hilbijêre',
        en: 'Choose your JOVX companion',
      );

  String get onboardingTwoBody => _pick(
        ar: 'هو اللي رح يرافقك، ينبهك للفرص ويساعدك تستفيد أكثر من عضويتك.',
        ku: 'Ew ê bi te re be, derfetên baş nîşanî te bide û alîkariya te bike ji endamtiya xwe zêdetir sûd werbigire.',
        en: 'Your companion will surface useful opportunities and help you get more value from your membership.',
      );

  String get assistantNasef => _pick(ar: 'ناصيف', ku: 'Nasif', en: 'Nasef');
  String get assistantAbuWatan => _pick(ar: 'أبو وطن', ku: 'Abu Watan', en: 'Abu Watan');
  String get assistantNasefBlurb => _pick(
        ar: 'سريع ومباشر ويركز على أقوى فرصة إلك.',
        ku: 'Rasterast e û li ser derfeta herî bihêz disekine.',
        en: 'Direct and quick, focused on your strongest opportunity.',
      );
  String get assistantAbuWatanBlurb => _pick(
        ar: 'قريب منك وبيعطيك النصيحة بطريقته.',
        ku: 'Nêzîk û germ e, şîreta xwe bi şêwaza xwe dide.',
        en: 'Warm and familiar, with advice in his own style.',
      );
  String get chooseAssistantFirst => _pick(
        ar: 'اختَر ناصيف أو أبو وطن أولاً.',
        ku: 'Pêşî Nasif an Abu Watan hilbijêre.',
        en: 'Choose Nasef or Abu Watan first.',
      );

  String adoptAssistant(String name) => _pick(
        ar: 'اعتمد $name',
        ku: '$name hilbijêre',
        en: 'Choose $name',
      );

  String get onboardingThreeTitle => _pick(
        ar: 'وفّر أكثر. اجمع نقاطًا. واربح.',
        ku: 'Zêdetir teserûf bike. Xal berhev bike. Xelat bistîne.',
        en: 'Save more. Collect points. Get rewarded.',
      );

  String get onboardingThreeBody => _pick(
        ar: 'استخدم JOVX عند الشركاء، تابع نقاطك، وادخل على الجوائز والمكافآت من تطبيق واحد.',
        ku: 'JOVX li cem hevkaran bikar bîne, xalên xwe bişopîne, û ji yek sepanê bigihîje xelat û mukafatan.',
        en: 'Use JOVX with partners, track your points, and unlock rewards and prizes from one app.',
      );

  String get next => _pick(ar: 'التالي', ku: 'Pêşve', en: 'Next');
  String get start => _pick(ar: 'ابدأ مع JOVX', ku: 'Bi JOVX dest pê bike', en: 'Get started');
  String get skip => _pick(ar: 'تخطي', ku: 'Derbas bike', en: 'Skip');
  String get savedSoFar => _pick(ar: 'وفّرت حتى الآن', ku: 'Teserûfa te heta niha', en: 'Saved so far');
  String get savedAmount => _pick(ar: '245,000 SYP', ku: '245,000 SYP', en: '245,000 SYP');
  String get familyIncluded => _pick(ar: 'يشمل توفير العائلة', ku: 'Teserûfa malbatê jî tê de ye', en: 'Family savings included');
  String get pointsLabel => _pick(ar: 'نقاطك', ku: 'Xalên te', en: 'Your points');
  String get rewardsLabel => _pick(ar: 'مكافآت وجوائز', ku: 'Mukafat û xelat', en: 'Rewards & prizes');

  String get loginTagline => _pick(
        ar: 'عضويتك. مكافآتك. توفيرك.',
        ku: 'Endamtiya te. Mukafatên te. Teserûfa te.',
        en: 'Your membership. Rewards. Savings.',
      );
  String get scanCard => _pick(ar: 'مسح كود البطاقة', ku: 'Koda kartê sken bike', en: 'Scan card code');
  String get loginHeroBenefits => _pick(
        ar: 'عروض حصرية • توفير دائم • مكافآت أكثر',
        ku: 'Pêşniyarên taybet • teserûfa berdewam • mukafatên zêdetir',
        en: 'Exclusive offers • everyday savings • more rewards',
      );
  String get phoneLogin => _pick(
        ar: 'الدخول برقم الهاتف',
        ku: 'Bi hejmara telefonê têkeve',
        en: 'Sign in with phone',
      );
  String get orMembershipData => _pick(ar: 'أو ادخل ببيانات العضوية', ku: 'An bi agahiyên endamtiyê têkeve', en: 'Or sign in with membership details');
  /// The phone sign-in button: card holders and partners use the same one.
  String get memberLogin => _pick(ar: 'دخول', ku: 'Têketin', en: 'Sign in');
  String get memberLoginHint => _pick(
        ar: 'استخدم رقم الهاتف أو رقم العضوية مع PIN.',
        ku: 'Hejmara telefonê an hejmara endamtiyê bi PIN re bikar bîne.',
        en: 'Use your phone or membership number with your PIN.',
      );
  String get identifier => _pick(ar: 'رقم الهاتف أو العضوية', ku: 'Telefon an hejmara endamtiyê', en: 'Phone or membership number');
  String get showPin => _pick(ar: 'إظهار PIN', ku: 'PIN nîşan bide', en: 'Show PIN');
  String get hidePin => _pick(ar: 'إخفاء PIN', ku: 'PIN veşêre', en: 'Hide PIN');
  String get forgotPin => _pick(ar: 'نسيت PIN؟', ku: 'PIN ji bîr kir?', en: 'Forgot PIN?');
  String get loginError => _pick(
        ar: 'تعذر تسجيل الدخول. تحقق من البيانات والاتصال.',
        ku: 'Têketin neçû serî. Agahî û girêdana xwe kontrol bike.',
        en: 'Could not sign in. Check your details and connection.',
      );

  // Sign-in failures and session expiry. Kurdish shows the English text until
  // a reviewed Kurdish translation exists; do not machine-translate it here.
  String get loginInvalidCredentials => _pick(
        ar: 'رقم العضوية أو الهاتف أو PIN غير صحيح.',
        ku: 'The membership number, phone or PIN is incorrect.',
        en: 'The membership number, phone or PIN is incorrect.',
      );
  String loginLocked(int? minutes) => minutes == null
      ? _pick(
          ar: 'تم قفل الدخول مؤقتاً. حاول لاحقاً.',
          ku: 'Sign-in is temporarily locked. Try again later.',
          en: 'Sign-in is temporarily locked. Try again later.',
        )
      : _pick(
          ar: 'تم قفل الدخول مؤقتاً. حاول بعد $minutes دقيقة.',
          ku: 'Sign-in is temporarily locked. Try again in $minutes min.',
          en: 'Sign-in is temporarily locked. Try again in $minutes min.',
        );
  String loginRateLimited(int? minutes) => minutes == null
      ? _pick(
          ar: 'محاولات كثيرة جداً. حاول لاحقاً.',
          ku: 'Too many attempts. Try again later.',
          en: 'Too many attempts. Try again later.',
        )
      : _pick(
          ar: 'محاولات كثيرة جداً. حاول بعد $minutes دقيقة.',
          ku: 'Too many attempts. Try again in $minutes min.',
          en: 'Too many attempts. Try again in $minutes min.',
        );
  String get loginNotAMember => _pick(
        ar: 'هذا الحساب ليس حساب عضو. استخدم دخول الشركاء.',
        ku: 'This is not a member account. Use partner sign in.',
        en: 'This is not a member account. Use partner sign in.',
      );
  String get loginFamilyAccount => _pick(
        ar: 'هذا حساب فرد من العائلة. ادخل من «عضو من العائلة».',
        ku: 'This is a family account. Sign in with "Family member".',
        en: 'This is a family account. Sign in with "Family member".',
      );
  String get loginNotAFamilyAccount => _pick(
        ar: 'هذا الرقم ليس لحساب فرد من العائلة. صاحب البطاقة يدخل برقم الهاتف أو رقم العضوية.',
        ku: 'This number is not a family account. Card holders sign in with their phone or membership number.',
        en: 'This number is not a family account. Card holders sign in with their phone or membership number.',
      );
  String get familyLoginInvalidCredentials => _pick(
        ar: 'رقم الهاتف أو PIN غير صحيح.',
        ku: 'The phone number or PIN is incorrect.',
        en: 'The phone number or PIN is incorrect.',
      );

  // Family account sign-in screen. Kurdish shows the English text until a
  // reviewed Kurdish translation exists.
  String get familySignInTitle => _pick(ar: 'دخول فرد العائلة', ku: 'Family member sign in', en: 'Family member sign in');
  String get familySignInHeading => _pick(ar: 'أهلاً بك في JOVX', ku: 'Welcome to JOVX', en: 'Welcome to JOVX');
  String get familySignInBody => _pick(
        ar: 'ادخل برقم هاتفك وPIN المكوّن من 6 أرقام الذي اختاره لك صاحب البطاقة.',
        ku: 'Sign in with your phone number and the 6-digit PIN the card holder chose for you.',
        en: 'Sign in with your phone number and the 6-digit PIN the card holder chose for you.',
      );
  String get familySignInPhone => _pick(ar: 'رقم الهاتف', ku: 'Phone number', en: 'Phone number');
  String get familySignInPhoneExample => '0987 654 321';

  /// The `+963` is isolated left to right so the plus stays in front of it in Arabic.
  String get familySignInPhoneHelp => _pick(
        ar: 'يُقبل مع \u2066+963\u2069 أو مع الصفر أو بدونهما.',
        ku: 'Accepted with +963, with the leading zero, or without either.',
        en: 'Accepted with +963, with the leading zero, or without either.',
      );
  String get familySignInPin => _pick(ar: 'PIN من 6 أرقام', ku: '6-digit PIN', en: '6-digit PIN');
  String get familySignInSubmit => _pick(ar: 'تسجيل الدخول', ku: 'Sign in', en: 'Sign in');
  String get familySignInIncomplete => _pick(
        ar: 'أدخل رقم الهاتف وPIN من 6 أرقام.',
        ku: 'Enter your phone number and a 6-digit PIN.',
        en: 'Enter your phone number and a 6-digit PIN.',
      );
  String get familySignInForgotPin => _pick(
        ar: 'نسيت PIN؟ اطلب من صاحب البطاقة رمزاً جديداً من صفحة «العائلة».',
        ku: 'Forgot your PIN? Ask the card holder for a new one from the "Family" page.',
        en: 'Forgot your PIN? Ask the card holder for a new one from the "Family" page.',
      );

  String get loginNetwork => _pick(
        ar: 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.',
        ku: 'Could not reach the server. Check your internet connection.',
        en: 'Could not reach the server. Check your internet connection.',
      );
  String get loginTryAgain => _pick(
        ar: 'تعذر تسجيل الدخول. حاول مرة أخرى.',
        ku: 'Could not sign in. Try again.',
        en: 'Could not sign in. Try again.',
      );
  String get signInMethodUnavailable => _pick(
        ar: 'هذه الطريقة في الدخول غير متاحة في هذا الإصدار بعد.',
        // Kurdish needs a reviewed translation; English until then.
        ku: 'This sign-in method is not available in this version yet.',
        en: 'This sign-in method is not available in this version yet.',
      );
  String get sessionExpired => _pick(
        ar: 'انتهت جلسة الدخول. سجّل الدخول من جديد.',
        ku: 'Your session has ended. Sign in again.',
        en: 'Your session has ended. Sign in again.',
      );

  String get otherLoginOptions => _pick(ar: 'الدخول بطرق أخرى', ku: 'Bi rêyên din têkeve', en: 'Other ways to sign in');
  String get otherLoginHint => _pick(ar: 'اختر الدخول برقم الهاتف، كعضو من العائلة، كزائر أو كشريك.', ku: 'Bi telefonê, wek endamê malbatê, mêvan an hevkar têkeve.', en: 'Use phone sign-in, family access, guest mode or partner access.');
  String get chooseLoginType => _pick(ar: 'اختر نوع الدخول المناسب لك.', ku: 'Cureyê têketinê yê guncaw hilbijêre.', en: 'Choose the sign-in type that fits you.');
  String get familyMember => _pick(ar: 'عضو من العائلة', ku: 'Endamek ji malbatê', en: 'Family member');
  String get familyMemberHint => _pick(ar: 'الدخول بحساب فرد مرتبط بعضوية JOVX.', ku: 'Bi hesabekî malbatê yê girêdayî endamtiya JOVX têkeve.', en: 'Sign in with a family account linked to a JOVX membership.');
  String get guest => _pick(ar: 'الدخول كزائر', ku: 'Wek mêvan têkeve', en: 'Continue as guest');
  String get guestHint => _pick(ar: 'استكشف التطبيق بدون تسجيل دخول كامل.', ku: 'Bê têketina tam sepanê keşf bike.', en: 'Explore the app without a full sign-in.');
  String get partner => _pick(ar: 'الدخول كشريك', ku: 'Wek hevkar têkeve', en: 'Partner sign in');
  String get partnerHint => _pick(ar: 'لوحة دخول شركاء JOVX وإدارة النشاط.', ku: 'Têketina hevkarên JOVX û rêveberiya karê.', en: 'JOVX partner access and business management.');
  String get courier => _pick(ar: 'الدخول كمندوب JOVX', ku: 'Wek kuryerê JOVX têkeve', en: 'JOVX courier sign in');
  String get courierHint => _pick(ar: 'الوصول إلى مهام التوصيل والتتبع.', ku: 'Bigihîje erkên radestkirinê û şopandinê.', en: 'Access delivery and tracking tasks.');
}
