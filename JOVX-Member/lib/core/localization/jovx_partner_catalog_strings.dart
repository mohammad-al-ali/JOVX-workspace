import 'jovx_l10n.dart';

/// Texts of the partner's products tab and product form (Arabic, RTL).
abstract final class JovxPartnerCatalogStrings {
  static String get title => jovxL10n.partnerCatalogTitle;
  static String get add => jovxL10n.partnerCatalogAdd;
  static String get empty => jovxL10n.partnerCatalogEmpty;
  static String get emptyHint => jovxL10n.partnerCatalogEmptyHint;
  static String get noStore => jovxL10n.partnerCatalogNoStore;
  static String get loadFailed => jovxL10n.partnerCatalogLoadFailed;
  static String count(int n) => jovxL10n.partnerCatalogCount(n);

  static String get currency => jovxL10n.commonCurrencySyp;
  static String memberPrice(String v) => jovxL10n.partnerCatalogMemberPrice(v);
  static String points(String v) => jovxL10n.partnerCatalogPoints(v);
  static String stock(int n) => jovxL10n.partnerCatalogStock(n);
  static String get outOfStock => jovxL10n.partnerCatalogOutOfStock;
  static String reason(String text) => jovxL10n.partnerCatalogReason(text);

  static Map<String, String> get review => <String, String>{
    'pending': jovxL10n.partnerCatalogReviewPending,
    'approved': jovxL10n.partnerCatalogReviewApproved,
    'rejected': jovxL10n.partnerCatalogReviewRejected,
    'hidden': jovxL10n.partnerCatalogReviewHidden,
  };
  static String get shown => jovxL10n.partnerCatalogShown;
  static String get outOfStockState => jovxL10n.partnerCatalogOutOfStockState;
  static String get unlimitedStock => jovxL10n.partnerCatalogUnlimitedStock;

  // Filters of the list
  static String get filterAll => jovxL10n.commonAll;
  static String get filterShown => jovxL10n.partnerCatalogFilterShown;
  static String get filterPending => jovxL10n.partnerCatalogFilterPending;
  static String get filterNotShown => jovxL10n.partnerCatalogFilterNotShown;
  static String get filterTitle => jovxL10n.partnerCatalogFilterTitle;
  static String get emptyFilter => jovxL10n.partnerCatalogEmptyFilter;
  static String get hiddenByYou => jovxL10n.partnerCatalogHiddenByYou;

  // Actions
  static String get edit => jovxL10n.partnerCatalogEdit;
  static String get editStock => jovxL10n.partnerCatalogEditStock;
  static String get hide => jovxL10n.partnerCatalogHide;
  static String get show => jovxL10n.partnerCatalogShow;
  static String get delete => jovxL10n.partnerCatalogDelete;
  static String get nowHidden => jovxL10n.partnerCatalogNowHidden;
  static String get nowShown => jovxL10n.partnerCatalogNowShown;
  static String get stockTitle => jovxL10n.partnerCatalogStockTitle;
  static String get stockHelp => jovxL10n.partnerCatalogStockHelp;
  static String get stockSaved => jovxL10n.partnerCatalogStockSaved;
  static String get stockInvalid => jovxL10n.partnerCatalogStockInvalid;
  static String get deleteTitle => jovxL10n.partnerCatalogDeleteTitle;
  static String deleteBody(String name) => jovxL10n.partnerCatalogDeleteBody(name);
  static String get deleted => jovxL10n.partnerCatalogDeleted;
  static String get cancel => jovxL10n.commonCancel;
  static String get save => jovxL10n.partnerCatalogSave;

  // Form
  static String get newTitle => jovxL10n.partnerCatalogNewTitle;
  static String get editTitle => jovxL10n.partnerCatalogEditTitle;
  static String get reviewNote => jovxL10n.partnerCatalogReviewNote;
  static String get name => jovxL10n.partnerCatalogName;
  static String get category => jovxL10n.partnerCatalogCategory;
  static String get description => jovxL10n.partnerCatalogDescription;
  static String get price => jovxL10n.partnerCatalogPrice;
  static String get autoNote => jovxL10n.partnerCatalogAutoNote;
  static String get customMemberPrice => jovxL10n.partnerCatalogCustomMemberPrice;
  static String get customMemberPriceHelp => jovxL10n.partnerCatalogCustomMemberPriceHelp;
  static String get pointsLabel => jovxL10n.partnerCatalogPointsLabel;
  static String get pointsHelpWaiting => jovxL10n.partnerCatalogPointsHelpWaiting;
  static String pointsHelp(String minimum) => jovxL10n.partnerCatalogPointsHelp(minimum);
  static String pointsEarned(String points) =>
      jovxL10n.partnerCatalogPointsEarned(points);
  static String get pointsRequired => jovxL10n.partnerCatalogPointsRequired;
  static String pointsBelowMinimum(String minimum) => jovxL10n.partnerCatalogPointsBelowMinimum(minimum);
  static String currentMemberPrice(String v) => jovxL10n.partnerCatalogCurrentMemberPrice(v);
  static String get trackStock => jovxL10n.partnerCatalogTrackStock;
  static String get trackStockHelp => jovxL10n.partnerCatalogTrackStockHelp;
  static String get quantity => jovxL10n.partnerCatalogQuantity;
  static String get submit => jovxL10n.partnerCatalogSubmit;
  static String get saving => jovxL10n.partnerCatalogSaving;
  static String get required => jovxL10n.partnerCatalogRequired;
  static String get priceInvalid => jovxL10n.partnerCatalogPriceInvalid;
  static String get memberPriceAbovePrice => jovxL10n.partnerCatalogMemberPriceAbovePrice;
  static String get savedForReview => jovxL10n.partnerCatalogSavedForReview;
  static String get saved => jovxL10n.partnerCatalogSaved;
  static String get resubmitUnchanged => jovxL10n.partnerCatalogResubmitUnchanged;
  static String get resubmitStockOnly => jovxL10n.partnerCatalogResubmitStockOnly;

  // Images
  static String imagesTitle(int n, int max) => jovxL10n.partnerCatalogImagesTitle(n, max);
  static String get imagesHelp => jovxL10n.partnerCatalogImagesHelp;
  static String get imagesAfterSave => jovxL10n.partnerCatalogImagesAfterSave;
  static String get addImage => jovxL10n.partnerCatalogAddImage;
  static String get imageAdded => jovxL10n.partnerCatalogImageAdded;
  static String get imageRemoved => jovxL10n.partnerCatalogImageRemoved;
  static String get imagePickFailed => jovxL10n.partnerCatalogImagePickFailed;
  static String get imageNotOnWeb => jovxL10n.partnerCatalogImageNotOnWeb;

  static Map<String, String> get errors => <String, String>{
    'MEMBER_PRICE_BELOW_MINIMUM_DISCOUNT': jovxL10n.partnerCatalogErrorsMemberPriceBelowMinimumDiscount,
    'POINTS_BELOW_MINIMUM': jovxL10n.partnerCatalogErrorsPointsBelowMinimum,
    'INVALID_PRICE': jovxL10n.partnerCatalogErrorsInvalidPrice,
    'INVALID_PRODUCT_NAME': jovxL10n.partnerCatalogErrorsInvalidProductName,
    'INVALID_STOCK': jovxL10n.partnerCatalogErrorsInvalidStock,
    'STOCK_NOT_TRACKED': jovxL10n.partnerCatalogErrorsStockNotTracked,
    'CATEGORY_NOT_FOUND': jovxL10n.partnerCatalogErrorsCategoryNotFound,
    'PRODUCT_CHANGED_RELOAD': jovxL10n.partnerCatalogErrorsProductChangedReload,
    'PRODUCT_NOT_FOUND': jovxL10n.partnerCatalogErrorsProductNotFound,
    'STORE_NOT_FOUND': jovxL10n.partnerCatalogErrorsStoreNotFound,
    'REQUEST_ID_REUSED': jovxL10n.partnerCatalogErrorsRequestIdReused,
    'TOO_MANY_IMAGES': jovxL10n.partnerCatalogErrorsTooManyImages,
    'IMAGE_TOO_LARGE': jovxL10n.partnerCatalogErrorsImageTooLarge,
    'IMAGE_TYPE_NOT_ALLOWED': jovxL10n.partnerCatalogErrorsImageTypeNotAllowed,
    'IMAGE_UNREADABLE': jovxL10n.partnerCatalogErrorsImageUnreadable,
    'IMAGE_UPLOAD_IN_PROGRESS': jovxL10n.partnerCatalogErrorsImageUploadInProgress,
    'IMAGE_PROCESSING_BUSY': jovxL10n.partnerCatalogErrorsImageProcessingBusy,
    'IMAGE_STORAGE_NOT_CONFIGURED': jovxL10n.partnerCatalogErrorsImageStorageNotConfigured,
    'IMAGE_NOT_FOUND': jovxL10n.partnerCatalogErrorsImageNotFound,
    'INVALID_REQUEST': jovxL10n.partnerCatalogErrorsInvalidRequest,
    'FORBIDDEN': jovxL10n.partnerCatalogErrorsForbidden,
    'AUTH_REQUIRED': jovxL10n.partnerCatalogErrorsAuthRequired,
    'NETWORK_ERROR': jovxL10n.partnerCatalogErrorsNetworkError,
  };
  static String get unknownError => jovxL10n.partnerCatalogUnknownError;

  // Preview of the product as the customer sees it.
  static String get previewTitle => jovxL10n.partnerCatalogPreviewTitle;
  static String get previewHelp => jovxL10n.partnerCatalogPreviewHelp;
  static String get previewNamePlaceholder => jovxL10n.partnerCatalogPreviewNamePlaceholder;
  static String get previewPending => jovxL10n.partnerCatalogPreviewPending;
  static String get previewHiddenNoStock => jovxL10n.partnerCatalogPreviewHiddenNoStock;
  static String get previewHiddenUnpublished => jovxL10n.partnerCatalogPreviewHiddenUnpublished;
  static String get previewVisible => jovxL10n.partnerCatalogPreviewVisible;
  static String get previewQuoteFailed => jovxL10n.partnerCatalogPreviewQuoteFailed;
  static String get previewMemberPriceHint => jovxL10n.partnerCatalogPreviewMemberPriceHint;
}
