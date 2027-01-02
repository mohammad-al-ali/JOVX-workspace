import 'jovx_l10n.dart';

/// Texts of the partner's point of sale: start, scan, invoice, receipt (Arabic, RTL).
abstract final class JovxPartnerSalesStrings {
  // Start
  static String get startTitle => jovxL10n.partnerSalesStartTitle;
  static String get storeLabel => jovxL10n.partnerSalesStoreLabel;
  static String get typeCode => jovxL10n.partnerSalesTypeCode;
  static String get codeHint => jovxL10n.partnerSalesCodeHint;
  static String get continueButton => jovxL10n.partnerSalesContinueButton;
  static String get scanning => jovxL10n.partnerSalesScanning;
  static String get scanPageHint => jovxL10n.partnerSalesScanPageHint;
  static String get partnerInactive => jovxL10n.partnerSalesPartnerInactive;
  static String get noActiveStore => jovxL10n.partnerSalesNoActiveStore;
  static String get noScanRight => jovxL10n.partnerSalesNoScanRight;

  // Invoice
  static String get invoiceTitle => jovxL10n.partnerSalesInvoiceTitle;
  static String get searchHint => jovxL10n.partnerSalesSearchHint;
  static String get clearSearch => jovxL10n.partnerSalesClearSearch;
  static String get tapHint => jovxL10n.partnerSalesTapHint;
  static String get tapHintEdit => jovxL10n.partnerSalesTapHintEdit;
  static String editLine(String name) => jovxL10n.partnerSalesEditLine(name);
  static String discount(String percent) => jovxL10n.partnerSalesDiscount(percent);
  static String priceBefore(String price) => jovxL10n.partnerSalesPriceBefore(price);
  static String get priceAfter => jovxL10n.partnerSalesPriceAfter;
  static String priceAtMost(String price) => jovxL10n.partnerSalesPriceAtMost(price);
  static String get pointsField => jovxL10n.partnerSalesPointsField;
  static String pointsAtLeast(String points) => jovxL10n.partnerSalesPointsAtLeast(points);
  static String get perPiece => jovxL10n.partnerSalesPerPiece;
  static String get restoreTerms => jovxL10n.partnerSalesRestoreTerms;
  static String get save => jovxL10n.partnerSalesSave;
  static String get freeButton => jovxL10n.partnerSalesFreeButton;
  static String get noMatch => jovxL10n.partnerSalesNoMatch;
  static String get addFirst => jovxL10n.partnerSalesAddFirst;
  static String addProduct(String name) => jovxL10n.partnerSalesAddProduct(name);
  static String reduceProduct(String name) => jovxL10n.partnerSalesReduceProduct(name);
  static String pieces(int n) => jovxL10n.partnerSalesPieces(n);
  static String get review => jovxL10n.partnerSalesReview;
  static String confirmAmount(String amount) => jovxL10n.partnerSalesConfirmAmount(amount);
  static String requested(int n) => jovxL10n.partnerSalesRequested(n);
  static String get unavailable => jovxL10n.partnerSalesUnavailable;
  static String get aboveStock => jovxL10n.partnerSalesAboveStock;
  static String get freeTitle => jovxL10n.partnerSalesFreeTitle;
  static String get addFreeLine => jovxL10n.partnerSalesAddFreeLine;
  static String get freeName => jovxL10n.partnerSalesFreeName;
  static String get freeDefaultName => jovxL10n.partnerSalesFreeDefaultName;
  static String get addLine => jovxL10n.partnerSalesAddLine;
  static String get removeLine => jovxL10n.partnerSalesRemoveLine;
  static String removed(String name) => jovxL10n.partnerSalesRemoved(name);
  static String get undo => jovxL10n.partnerSalesUndo;
  static String get leaveTitle => jovxL10n.partnerSalesLeaveTitle;
  static String get leaveBody => jovxL10n.partnerSalesLeaveBody;
  static String get leaveStay => jovxL10n.partnerSalesLeaveStay;
  static String get leave => jovxL10n.partnerSalesLeave;
  static String get noProducts => jovxL10n.partnerSalesNoProducts;
  static String get outOfStock => jovxL10n.partnerSalesOutOfStock;
  static String stock(int n) => jovxL10n.partnerSalesStock(n);
  static String memberPrice(String price) => jovxL10n.partnerSalesMemberPrice(price);
  static String pointsEach(String points) => jovxL10n.partnerSalesPointsEach(points);
  static String get grossLabel => jovxL10n.partnerSalesGrossLabel;
  static String get percentLabel => jovxL10n.partnerSalesPercentLabel;
  static String get percentRange => jovxL10n.partnerSalesPercentRange;
  static String get memberPays => jovxL10n.partnerSalesMemberPays;
  static String get approxNet => jovxL10n.partnerSalesApproxNet;
  static String get approxNote => jovxL10n.partnerSalesApproxNote;
  static String get cartTotal => jovxL10n.partnerSalesCartTotal;
  static String get saving => jovxL10n.partnerSalesSaving;
  static String get confirmBody => jovxL10n.partnerSalesConfirmBody;
  static String get back => jovxL10n.commonBack;

  // Receipt
  static String get receiptTitle => jovxL10n.partnerSalesReceiptTitle;
  static String get justSold => jovxL10n.partnerSalesJustSold;
  static String get done => jovxL10n.partnerSalesDone;
  static String get newSale => jovxL10n.partnerSalesNewSale;
  static String get requestCancel => jovxL10n.partnerSalesRequestCancel;
  static String get cancelTitle => jovxL10n.partnerSalesCancelTitle;
  static String get cancelBody => jovxL10n.partnerSalesCancelBody;
  static String get cancelReason => jovxL10n.partnerSalesCancelReason;
  static String get cancelSend => jovxL10n.partnerSalesCancelSend;
  static String get cancelSent => jovxL10n.partnerSalesCancelSent;
  static String get cancelPending => jovxL10n.partnerSalesCancelPending;
  static String get cancelRejected => jovxL10n.partnerSalesCancelRejected;
  static String get cancelExpired => jovxL10n.partnerSalesCancelExpired;
  static String get cancelledBadge => jovxL10n.partnerSalesCancelledBadge;
  static String get retry => jovxL10n.commonRetry;

  // Server answers (error codes)
  static Map<String, String> get errors => <String, String>{
    'MEMBER_SCAN_INVALID': jovxL10n.partnerSalesErrorsMemberScanInvalid,
    'MEMBERSHIP_EXPIRED': jovxL10n.partnerSalesErrorsMembershipExpired,
    'CARD_NOT_ACTIVE': jovxL10n.partnerSalesErrorsCardNotActive,
    'SCAN_NOT_FOUND': jovxL10n.partnerSalesErrorsScanNotFound,
    'SCAN_ALREADY_USED': jovxL10n.partnerSalesErrorsScanAlreadyUsed,
    'SCAN_EXPIRED': jovxL10n.partnerSalesErrorsScanExpired,
    'FAMILY_ACCOUNT_REMOVED': jovxL10n.partnerSalesErrorsFamilyAccountRemoved,
    'INSUFFICIENT_WALLET_BALANCE': jovxL10n.partnerSalesErrorsInsufficientWalletBalance,
    'OUT_OF_STOCK': jovxL10n.partnerSalesErrorsOutOfStock,
    'PRODUCT_NOT_AVAILABLE': jovxL10n.partnerSalesErrorsProductNotAvailable,
    'PRODUCT_NOT_FOUND': jovxL10n.partnerSalesErrorsProductNotFound,
    'INVALID_SALE_LINES': jovxL10n.partnerSalesErrorsInvalidSaleLines,
    'INVALID_AMOUNT': jovxL10n.partnerSalesErrorsInvalidAmount,
    'DISCOUNT_BELOW_MINIMUM': jovxL10n.partnerSalesErrorsDiscountBelowMinimum,
    'POINTS_BELOW_MINIMUM': jovxL10n.partnerSalesErrorsPointsBelowMinimum,
    'REQUEST_ID_REUSED': jovxL10n.partnerSalesErrorsRequestIdReused,
    'CANCEL_ALREADY_PENDING': jovxL10n.partnerSalesErrorsCancelAlreadyPending,
    'CANCEL_WINDOW_CLOSED': jovxL10n.partnerSalesErrorsCancelWindowClosed,
    'SALE_ALREADY_CANCELLED': jovxL10n.partnerSalesErrorsSaleAlreadyCancelled,
    'SALE_NOT_YOURS': jovxL10n.partnerSalesErrorsSaleNotYours,
    'MEMBER_ACCOUNT_DELETED': jovxL10n.partnerSalesErrorsMemberAccountDeleted,
    'AUTH_REQUIRED': jovxL10n.partnerSalesErrorsAuthRequired,
    'NETWORK_ERROR': jovxL10n.partnerSalesErrorsNetworkError,
  };
  static String get forbidden => jovxL10n.partnerSalesForbidden;
  static String get unknownError => jovxL10n.partnerSalesUnknownError;

  // A product sold beyond the counted stock.
  static String get stockWarningTitle => jovxL10n.partnerSalesStockWarningTitle;
  static String stockWarningLine(String name, int requested, int available) =>
      jovxL10n.partnerSalesStockWarningLine(name, requested, available);
}
