import 'jovx_l10n.dart';

/// The partner's employees and their permissions. Permission names come from the server.
abstract final class JovxPartnerEmployeesStrings {
  static String get title => jovxL10n.partnerEmployeesTitle;
  static String get entrySubtitle => jovxL10n.partnerEmployeesEntrySubtitle;

  static String get add => jovxL10n.partnerEmployeesAdd;
  static String get empty => jovxL10n.partnerEmployeesEmpty;
  static String get emptySubtitle => jovxL10n.partnerEmployeesEmptySubtitle;
  static String get active => jovxL10n.partnerEmployeesActive;
  static String get stopped => jovxL10n.partnerEmployeesStopped;
  static String get stoppedByAdministration => jovxL10n.partnerEmployeesStoppedByAdministration;
  static String administrationNote(String reason) => reason.isEmpty
      ? jovxL10n.partnerEmployeesAdministrationNote
      : jovxL10n.partnerEmployeesAdministrationNoteWithReason(reason);
  static String get noPermissions => jovxL10n.partnerEmployeesNoPermissions;
  static String permissionCount(int count) => switch (count) {
    0 => noPermissions,
    1 => jovxL10n.partnerEmployeesPermissionCount1,
    2 => jovxL10n.partnerEmployeesPermissionCount2,
    <= 10 => jovxL10n.partnerEmployeesPermissionCount10(count),
    _ => jovxL10n.partnerEmployeesPermissionCountOther(count),
  };

  static String get name => jovxL10n.partnerEmployeesName;
  static String get phone => jovxL10n.partnerEmployeesPhone;
  static String get phoneHelp => jovxL10n.partnerEmployeesPhoneHelp;
  static String get pin => jovxL10n.partnerEmployeesPin;
  static String get pinConfirm => jovxL10n.partnerEmployeesPinConfirm;
  static String get pinHelp => jovxL10n.partnerEmployeesPinHelp;
  static String get stores => jovxL10n.partnerEmployeesStores;
  static String get permissions => jovxL10n.partnerEmployeesPermissions;
  static String get permissionsHelp => jovxL10n.partnerEmployeesPermissionsHelp;
  static String get required => jovxL10n.partnerEmployeesRequired;
  static String get pinSixDigits => jovxL10n.partnerEmployeesPinSixDigits;
  static String get pinMismatch => jovxL10n.partnerEmployeesPinMismatch;
  static String get storeRequired => jovxL10n.partnerEmployeesStoreRequired;
  static String get noActiveStore => jovxL10n.partnerEmployeesNoActiveStore;

  static String get created => jovxL10n.partnerEmployeesCreated;
  static String get savePermissions => jovxL10n.partnerEmployeesSavePermissions;
  static String get permissionsSaved => jovxL10n.partnerEmployeesPermissionsSaved;
  static String get changePin => jovxL10n.partnerEmployeesChangePin;
  static String get changePinHelp => jovxL10n.partnerEmployeesChangePinHelp;
  static String get pinChanged => jovxL10n.partnerEmployeesPinChanged;
  static String get stop => jovxL10n.partnerEmployeesStop;
  static String get stopBody => jovxL10n.partnerEmployeesStopBody;
  static String get stopConfirm => jovxL10n.partnerEmployeesStopConfirm;
  static String get reactivate => jovxL10n.partnerEmployeesReactivate;
  static String get reactivateBody => jovxL10n.partnerEmployeesReactivateBody;
  static String get reactivateConfirm => jovxL10n.partnerEmployeesReactivateConfirm;
  static String get stopDone => jovxL10n.partnerEmployeesStopDone;
  static String get reactivateDone => jovxL10n.partnerEmployeesReactivateDone;

  static Map<String, String> get errors => <String, String>{
    'PHONE_ALREADY_REGISTERED': jovxL10n.partnerEmployeesErrorsPhoneAlreadyRegistered,
    'INVALID_PHONE_NUMBER': jovxL10n.partnerEmployeesErrorsInvalidPhoneNumber,
    'PIN_TOO_WEAK': jovxL10n.partnerEmployeesErrorsPinTooWeak,
    'INVALID_EMPLOYEE_STORE': jovxL10n.partnerEmployeesErrorsInvalidEmployeeStore,
    'EMPLOYEE_NOT_FOUND': jovxL10n.partnerEmployeesErrorsEmployeeNotFound,
    'EMPLOYEE_SUSPENDED_BY_ADMINISTRATION': jovxL10n.partnerEmployeesErrorsEmployeeSuspendedByAdministration,
    'PERMISSION_NOT_DELEGABLE': jovxL10n.partnerEmployeesErrorsPermissionNotDelegable,
    'INVALID_REQUEST': jovxL10n.partnerEmployeesErrorsInvalidRequest,
    'FORBIDDEN': jovxL10n.partnerEmployeesErrorsForbidden,
    'AUTH_REQUIRED': jovxL10n.partnerEmployeesErrorsAuthRequired,
    'NETWORK_ERROR': jovxL10n.partnerEmployeesErrorsNetworkError,
  };
  static String get createUnknown => jovxL10n.partnerEmployeesCreateUnknown;
  static String get unknownError => jovxL10n.partnerEmployeesUnknownError;
}
