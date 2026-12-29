# Localization

Arabic is the only complete language. English and Kurdish are added as files; keys are English.

## Member app (`JOVX-Member`)

- Texts live in `lib/l10n/app_ar.arb` (the template). Widgets read them through `jovxL10n`, directly or through the
  `Jovx*Strings` classes. No literal user-facing text in widgets.
- `app_en.arb` and `app_ku.arb` hold the same keys. A key that is missing there shows the Arabic text.
  `flutter gen-l10n` prints how many are missing.
- Screen direction follows the language: the `textDirection` key of each file (`rtl` / `ltr`).
- The person chooses the language on the entry screens or in the account page. The app tells the server, which writes
  that account's notifications in it (`PUT /api/v1/notifications/language`).
- `jovx_scanner` and `jovx_image_upload` show their own Arabic texts until the app gives them others
  (`lib/core/localization/jovx_shared_package_texts.dart`).

## Server (`JOVX-backend`)

- Texts the server writes for a person (notification titles and bodies) live in
  `src/main/resources/messages.properties` (Arabic, the default and the fallback) and are handed around as
  `LocalizedText.of("key", values…)` until the recipient's language is known. Text someone typed is
  `LocalizedText.literal(...)`.
- Add a language with `messages_en.properties` / `messages_ku.properties`: the same keys; a missing one reads Arabic.
- The chosen language is in `account_languages` (`V50`). No row means Arabic. Notifications already raised keep the
  language they were written in.
- API errors are codes; the apps translate them.

## A language other than Arabic, English or Kurdish

Adding the files is not enough: the app's `JovxAppLanguage` list, the server's `LanguageRequest` pattern and the
`account_languages` check (a new migration) name the three languages.

## Not localized yet

- `JOVX-Admin`.
- Texts stored in the database: permission names, rating reasons, product categories, legal documents.
  The Member app also matches some category names in Arabic, so translating them needs a server change.
- Stored placeholder values such as the name of a deleted account.
