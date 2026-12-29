import 'jovx_l10n.dart';

/// Texts of the partner's «متجري» screens (Arabic, RTL).
abstract final class JovxPartnerStoreStrings {
  static String get title => jovxL10n.partnerStoreTitle;
  static String get accountEntry => jovxL10n.partnerStoreAccountEntry;
  static String get accountEntrySubtitle => jovxL10n.partnerStoreAccountEntrySubtitle;
  static String get empty => jovxL10n.partnerStoreEmpty;
  static String get loadFailed => jovxL10n.partnerStoreLoadFailed;

  static Map<String, String> get statuses => <String, String>{
    'ACTIVE': jovxL10n.partnerStoreStatusesActive,
    'PENDING': jovxL10n.partnerStoreStatusesPending,
    'SUSPENDED': jovxL10n.partnerStoreStatusesSuspended,
  };

  // Details card
  static String get detailsTitle => jovxL10n.partnerStoreDetailsTitle;
  static String get edit => jovxL10n.partnerStoreEdit;
  static String get category => jovxL10n.partnerStoreCategory;
  static String get location => jovxL10n.partnerStoreLocation;
  static String get phone => jovxL10n.partnerStorePhone;
  static String get map => jovxL10n.partnerStoreMap;
  static String get mapSet => jovxL10n.partnerStoreMapSet;
  static String get mapUnset => jovxL10n.partnerStoreMapUnset;
  static String get description => jovxL10n.partnerStoreDescription;
  static String get none => jovxL10n.partnerStoreNone;

  // Hours card
  static String get hoursTitle => jovxL10n.partnerStoreHoursTitle;
  static String get hoursUnset => jovxL10n.partnerStoreHoursUnset;
  static String get closed => jovxL10n.partnerStoreClosed;
  static String get hoursNote =>
      jovxL10n.partnerStoreHoursNote;
  static String get opens => jovxL10n.partnerStoreOpens;
  static String get closes => jovxL10n.partnerStoreCloses;
  static String get saveHours => jovxL10n.partnerStoreSaveHours;
  static String get hoursSaved => jovxL10n.partnerStoreHoursSaved;
  static String sameTimes(String day) => jovxL10n.partnerStoreSameTimes(day);

  static Map<int, String> get days => <int, String>{
    1: jovxL10n.partnerStoreDays1,
    2: jovxL10n.partnerStoreDays2,
    3: jovxL10n.partnerStoreDays3,
    4: jovxL10n.partnerStoreDays4,
    5: jovxL10n.partnerStoreDays5,
    6: jovxL10n.partnerStoreDays6,
    7: jovxL10n.partnerStoreDays7,
  };

  // Edit form
  static String get editTitle => jovxL10n.partnerStoreEditTitle;
  static String get name => jovxL10n.partnerStoreName;
  static String get city => jovxL10n.partnerStoreCity;
  static String get address => jovxL10n.partnerStoreAddress;
  static String get chooseCityFirst => jovxL10n.partnerStoreChooseCityFirst;
  static String get street => jovxL10n.partnerStoreStreet;
  static String get contactPhone => jovxL10n.partnerStoreContactPhone;
  static String get contactPhoneHelp => jovxL10n.partnerStoreContactPhoneHelp;
  static String get descriptionField => jovxL10n.partnerStoreDescriptionField;
  static String get useMyLocation => jovxL10n.partnerStoreUseMyLocation;
  static String get locating => jovxL10n.partnerStoreLocating;
  static String get locationHelp => jovxL10n.partnerStoreLocationHelp;
  static String get locationTaken => jovxL10n.partnerStoreLocationTaken;
  static String get clearLocation => jovxL10n.partnerStoreClearLocation;
  static String get locationFailed => jovxL10n.partnerStoreLocationFailed;
  static String get cancel => jovxL10n.commonCancel;
  static String get save => jovxL10n.partnerStoreSave;
  static String get saving => jovxL10n.partnerStoreSaving;
  static String get saved => jovxL10n.partnerStoreSaved;
  static String get required => jovxL10n.partnerStoreRequired;

  // Logo
  static String get logoTitle => jovxL10n.partnerStoreLogoTitle;
  static String get logoNone => jovxL10n.partnerStoreLogoNone;
  static String get logoUpload => jovxL10n.partnerStoreLogoUpload;
  static String get logoChange => jovxL10n.partnerStoreLogoChange;
  static String get logoRemove => jovxL10n.partnerStoreLogoRemove;
  static String get logoPendingPill => jovxL10n.partnerStoreLogoPendingPill;
  static String get logoRejectedPill => jovxL10n.partnerStoreLogoRejectedPill;
  static String get logoPendingNote => jovxL10n.partnerStoreLogoPendingNote;
  static String get logoPendingNoteFirst => jovxL10n.partnerStoreLogoPendingNoteFirst;
  static String get logoRejectedNote => jovxL10n.partnerStoreLogoRejectedNote;
  static String logoRejectedReason(String reason) => jovxL10n.partnerStoreLogoRejectedReason(reason);
  static String get logoSent => jovxL10n.partnerStoreLogoSent;
  static String get logoRemoved => jovxL10n.partnerStoreLogoRemoved;
  static String get logoRemoveTitle => jovxL10n.partnerStoreLogoRemoveTitle;
  static String get logoRemovePending => jovxL10n.partnerStoreLogoRemovePending;
  static String get logoRemoveRejected => jovxL10n.partnerStoreLogoRemoveRejected;
  static String get logoRemoveApproved => jovxL10n.partnerStoreLogoRemoveApproved;
  static String get logoConfirm => jovxL10n.partnerStoreLogoConfirm;

  // Social links
  static String get instagram => jovxL10n.partnerStoreInstagram;
  static String get facebook => jovxL10n.partnerStoreFacebook;
  static String get website => jovxL10n.partnerStoreWebsite;
  static String get instagramField => jovxL10n.partnerStoreInstagramField;
  static String get facebookField => jovxL10n.partnerStoreFacebookField;
  static String get websiteField => jovxL10n.partnerStoreWebsiteField;
  static String get linkHelp => jovxL10n.partnerStoreLinkHelp;

  static Map<String, String> get errors => <String, String>{
    'INVALID_INSTAGRAM_URL': jovxL10n.partnerStoreErrorsInvalidInstagramUrl,
    'INVALID_FACEBOOK_URL': jovxL10n.partnerStoreErrorsInvalidFacebookUrl,
    'INVALID_WEBSITE_URL': jovxL10n.partnerStoreErrorsInvalidWebsiteUrl,
    'IMAGE_TOO_LARGE': jovxL10n.partnerStoreErrorsImageTooLarge,
    'IMAGE_TYPE_NOT_ALLOWED': jovxL10n.partnerStoreErrorsImageTypeNotAllowed,
    'IMAGE_UNREADABLE': jovxL10n.partnerStoreErrorsImageUnreadable,
    'IMAGE_UPLOAD_IN_PROGRESS': jovxL10n.partnerStoreErrorsImageUploadInProgress,
    'IMAGE_PROCESSING_BUSY': jovxL10n.partnerStoreErrorsImageProcessingBusy,
    'IMAGE_STORAGE_FAILED': jovxL10n.partnerStoreErrorsImageStorageFailed,
    'IMAGE_STORAGE_NOT_CONFIGURED': jovxL10n.partnerStoreErrorsImageStorageNotConfigured,
    'STORE_NOT_FOUND': jovxL10n.partnerStoreErrorsStoreNotFound,
    'INVALID_STORE_HOURS': jovxL10n.partnerStoreErrorsInvalidStoreHours,
    'INVALID_PHONE_NUMBER': jovxL10n.partnerStoreErrorsInvalidPhoneNumber,
    'INVALID_REQUEST': jovxL10n.partnerStoreErrorsInvalidRequest,
    'PARTNER_NOT_FOUND': jovxL10n.partnerStoreErrorsPartnerNotFound,
    'FORBIDDEN': jovxL10n.partnerStoreErrorsForbidden,
    'AUTH_REQUIRED': jovxL10n.partnerStoreErrorsAuthRequired,
    'NETWORK_ERROR': jovxL10n.partnerStoreErrorsNetworkError,
  };
  static String get unknownError => jovxL10n.partnerStoreUnknownError;

  /// «متجري» tab: the store as customers see it.
  static String get storefrontNoStore => jovxL10n.partnerStoreStorefrontNoStore;
  static String get storefrontFailed => jovxL10n.partnerStoreStorefrontFailed;

  // «متجري» hub: manage the store, or see it as customers do.
  static String get hubNotPublic => jovxL10n.partnerStoreHubNotPublic;
  static String get hubManage => jovxL10n.partnerStoreHubManage;
  static String get hubCustomerView => jovxL10n.partnerStoreHubCustomerView;
  static String get hubPreviewAsMember => jovxL10n.partnerStoreHubPreviewAsMember;
  static String get hubCardTitle => jovxL10n.partnerStoreHubCardTitle;
  static String get hubCardHelp => jovxL10n.partnerStoreHubCardHelp;
  static String get sectionBasics => jovxL10n.partnerStoreSectionBasics;
  static String get sectionContact => jovxL10n.partnerStoreSectionContact;
  static String get sectionMap => jovxL10n.partnerStoreSectionMap;
  static String get sectionHours => jovxL10n.partnerStoreSectionHours;
  static String get mapHelpSet => jovxL10n.partnerStoreMapHelpSet;
  static String get mapHelpUnset => jovxL10n.partnerStoreMapHelpUnset;
  static String get mapEdit => jovxL10n.partnerStoreMapEdit;
}
