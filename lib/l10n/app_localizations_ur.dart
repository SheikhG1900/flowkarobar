// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get businesses => 'کاروبار';

  @override
  String get business => 'کاروبار';

  @override
  String get products => 'مصنوعات';

  @override
  String get product => 'مصنوعات';

  @override
  String get batches => 'بیچ';

  @override
  String get batch => 'بیچ';

  @override
  String get orderItems => 'آرڈر آئٹمز';

  @override
  String get orderLineGroups => 'آرڈر بنڈلز';

  @override
  String get orderCharges => 'آرڈر چارجز';

  @override
  String get bundlePackage => 'پیکج';

  @override
  String get deliveryLinePackage => 'پیکج';

  @override
  String get deliveryLineIndividual => 'انفرادی';

  @override
  String shipmentPackageAndIndividual(String packages, String items) {
    return '$packages پیکج · $items انفرادی';
  }

  @override
  String packagesProgress(String delivered, String obligation) {
    return '$delivered / $obligation پیکجز';
  }

  @override
  String get qtyToDeliverPackages => 'ڈیلیور کرنے کے پیکجز';

  @override
  String get bundleComponents => 'شامل';

  @override
  String get wholePackagesOnly => 'صرف مکمل پیکج ڈیلیور کریں';

  @override
  String get returnPackages => 'پیکج واپس کریں';

  @override
  String get qtyToReturnPackages => 'واپس کرنے کے پیکجز';

  @override
  String get wholePackagesReturnOnly => 'صرف مکمل پیکج واپس کریں';

  @override
  String packagesDeliveredCount(String count) {
    return '$count ڈیلیور ہوئے';
  }

  @override
  String get noPackagesToReturn => 'واپس کرنے کے لیے کوئی ڈیلیور پیکج نہیں';

  @override
  String get returnPackagesGoodsOnlyHint =>
      'منتخب کریں کہ یہ واپسی بدل کر بھیجی جائے گی یا آرڈر پر کلیم ہوگی۔ نقد واپسی الگ قدم ہے جب واجب الادا ہو۔';

  @override
  String get returnDispositionLabel => 'واپسی کی قسم';

  @override
  String get returnDispositionReplacement => 'تبدیلی';

  @override
  String get returnDispositionClaimed => 'کلیم';

  @override
  String get returnDispositionReplacementHint =>
      'مال واپس آتا ہے تاکہ آپ دوبارہ ڈیلیور کر سکیں۔ آرڈر کل اور واجب الادا نہیں بدلتے۔';

  @override
  String get returnDispositionClaimedHint =>
      'یہ رقم آرڈر پر سیٹل ہوتی ہے (نقد ادائیگی نہیں)۔ محفوظ کے بعد واپس نہیں ہو سکتی۔';

  @override
  String get confirmClaimedReturnTitle => 'کلیم واپسی کی تصدیق؟';

  @override
  String confirmClaimedReturnBody(String amount) {
    return 'یہ آرڈر پر $amount سیٹل کرے گی۔ بعد میں نہیں ہٹائی جا سکتی۔ گاہک واپسی ریکارڈ کرنے تک نقد نہیں جاتی۔';
  }

  @override
  String get confirmClaimedReturnDetails =>
      'یہ آرڈر پر کریڈٹ سیٹل کرے گی اور بعد میں نہیں ہٹائی جا سکتی۔ گاہک واپسی ریکارڈ کرنے تک نقد نہیں جاتی۔';

  @override
  String get confirmClaimedReturnAction => 'آرڈر پر کلیم کریں';

  @override
  String get markReturnAsClaimed => 'کلیم کے طور پر نشان زد کریں';

  @override
  String get markReturnAsClaimedHint =>
      'اس واپسی کو آرڈر پر سیٹل کریں۔ واپس نہیں ہو سکتا۔';

  @override
  String get returnClaimedSuccess => 'واپسی کلیم کے طور پر نشان زد';

  @override
  String get markDamagedStock => 'خراب نشان زد کریں';

  @override
  String get reduceDamagedStock => 'خراب کم کریں';

  @override
  String get returnDamagedStockTitle => 'خراب اسٹاک';

  @override
  String get returnDamagedStockHint =>
      'واپسی مقدار کو DAMAGED پول میں بھیجیں (AUTO اسے چھوڑتا ہے)، یا خراب مقدار کو دوبارہ قابلِ فروخت بنائیں۔';

  @override
  String get damagedQuantityLabel => 'خراب مقدار';

  @override
  String damagedQtyProgress(String damaged, String returned) {
    return '$damaged / $returned خراب';
  }

  @override
  String get damagedBatchLabel => 'خراب';

  @override
  String get damagedBatchLabelSystemHint =>
      'DAMAGED ہمیشہ خصوصی رہتا ہے اور ہٹایا نہیں جا سکتا — AUTO FEFO اسے ہمیشہ چھوڑتا ہے۔';

  @override
  String get damagedBatchLabelLocked =>
      'خراب پول لاٹس پر DAMAGED لیبل رہتا ہے۔ مقدار دوبارہ قابلِ فروخت بنانے کے لیے واپسی پر خراب کم کریں استعمال کریں۔';

  @override
  String get discardDamagedStock => 'مسترد کریں';

  @override
  String get discardDamagedStockTitle => 'خراب مسترد کریں';

  @override
  String get discardDamagedStockHint =>
      'خراب مقدار کو انوینٹری نقصان (لاٹ لاگت پر خرچ) کے طور پر استعمال کریں۔ تاریخ کے لیے لاٹ رہتا ہے۔';

  @override
  String get discardDamagedQuantity => 'مسترد کرنے کی مقدار';

  @override
  String get discardDamagedLossPreview => 'نقصان کی رقم';

  @override
  String get discardDamagedSuccess => 'خراب اسٹاک مسترد ہو گیا';

  @override
  String get discardDamagedNotes => 'وجہ (اختیاری)';

  @override
  String get recordedDamagedLosses => 'درج شدہ نقصانات';

  @override
  String get recordedDamagedLossesEmpty =>
      'اس لاٹ کے لیے ابھی کوئی نقصان درج نہیں۔';

  @override
  String discardDamagedQtyProgress(String qty, String remaining) {
    return '$qty / $remaining مسترد';
  }

  @override
  String get sellableReturnQuantity => 'قابلِ فروخت';

  @override
  String get damagedStockUpdated => 'خراب اسٹاک اپ ڈیٹ ہو گیا';

  @override
  String get damagedStockLocked =>
      'اس لائن کے لیے خراب اسٹاک ایڈجسٹمنٹ مقفل ہے (لاٹ دستیاب نہیں)۔';

  @override
  String get enterDamagedQuantity => 'خراب نشان زد کرنے کی مقدار';

  @override
  String get enterReduceDamagedQuantity => 'دوبارہ قابلِ فروخت بنانے کی مقدار';

  @override
  String get noDamagedStockLines =>
      'اس واپسی پر ایڈجسٹ کرنے کے لیے کوئی ریسٹاک لاٹ نہیں۔';

  @override
  String get returnClaimBlockedPending =>
      'کلیم نہیں ہو سکتا۔ اس واپسی کے لیے کافی باقی مقدار نہیں بچتی (دوبارہ ڈیلیور/وصول ہو چکی ہے)۔';

  @override
  String get markReturnAsClaimedUnavailable => 'کلیم نہیں ہو سکتا';

  @override
  String get returnCredit => 'واپسی کریڈٹ';

  @override
  String get openRelatedOrder => 'آرڈر کھولیں';

  @override
  String get saleReturn => 'فروخت کی واپسی';

  @override
  String get purchaseReturn => 'خرید کی واپسی';

  @override
  String get netOrderTotal => 'خالص آرڈر کل';

  @override
  String get cashRefunded => 'نقد واپسی';

  @override
  String get payableToCustomer => 'گاہک کو واجب الادا';

  @override
  String get recordCustomerRefund => 'گاہک کو رقم واپس کریں';

  @override
  String get customerRefundRecorded => 'گاہک کی رقم واپسی ریکارڈ ہو گئی';

  @override
  String get issueCashRefund => 'نقد رقم واپس کریں';

  @override
  String get refundAmount => 'واپسی کی رقم';

  @override
  String get refundAccountRequired => 'نقد واپسی کے لیے اکاؤنٹ منتخب کریں';

  @override
  String get returnPackagesSuccess => 'واپسی ریکارڈ ہو گئی';

  @override
  String get confirmReturnPackages => 'واپس کریں';

  @override
  String get salesTax => 'سیلز ٹیکس';

  @override
  String get salesTaxPercent => 'سیلز ٹیکس %';

  @override
  String get salesTaxOnItemsHint => 'رعایت کے بعد آئٹمز کے کل پر لاگو';

  @override
  String get editSalesTax => 'سیلز ٹیکس ترمیم کریں';

  @override
  String get deliveryCharge => 'ڈیلیوری';

  @override
  String get packingCharge => 'پیکنگ';

  @override
  String get goodsDeliveries => 'مال ڈیلیوری';

  @override
  String get goodsDeliveryLines => 'ڈیلیوری لائنز';

  @override
  String get goodsReceipts => 'مال وصولی';

  @override
  String get goodsReceiptLines => 'مال وصولی لائنز';

  @override
  String get partiallyDelivered => 'جزوی ڈیلیوری';

  @override
  String get partiallyReceived => 'جزوی وصولی';

  @override
  String get recordSupplierRefund => 'سپلائر ریفنڈ';

  @override
  String get supplierRefundRecorded => 'سپلائر ریفنڈ درج ہو گیا';

  @override
  String get receivableFromSupplier => 'سپلائر سے قابلِ وصول';

  @override
  String get returnPurchaseGoods => 'سپلائر کو واپس کریں';

  @override
  String get returnPurchaseSuccess => 'خرید واپسی درج ہو گئی';

  @override
  String get returnPurchaseHint =>
      'موصول مقدار سپلائر کو واپس کریں۔ کلیم آرڈر پر کریڈٹ لگاتا ہے؛ تبدیلی دوبارہ وصول کی گنجائش کھولتی ہے۔';

  @override
  String get returnFromAnyOpenStock => 'کوئی بھی کھلا اسٹاک';

  @override
  String get returnBatchLabelHint =>
      'اختیاری۔ اسٹاک صرف اس بیچ لیبل سے لیا جائے گا (جیسے DAMAGED)۔';

  @override
  String returnStockAvailable(String qty) {
    return '$qty اسٹاک دستیاب';
  }

  @override
  String get lotBatchOnReceive => 'بیچ لیبل (اختیاری)';

  @override
  String get lotExpiryOnReceive => 'میعاد (اختیاری)';

  @override
  String get receiveShipmentHint =>
      'مقدار اسٹاک میں جائے گی۔ اختیاری بیچ لیبل اور میعاد لاٹ پر محفوظ ہوتی ہے۔';

  @override
  String get deliverShipment => 'آئٹمز ڈیلیور کریں';

  @override
  String get qtyToDeliver => 'ڈیلیور مقدار';

  @override
  String get fillOpenQuantity => 'تمام باقی';

  @override
  String get deliveriesSection => 'ڈیلیوریز';

  @override
  String get receiptsSection => 'رسیدیں';

  @override
  String get returnsSection => 'واپسیاں';

  @override
  String get deliveryDetails => 'ڈیلیوری تفصیل';

  @override
  String deliverySequence(int number) {
    return '#$number';
  }

  @override
  String get receiptDetails => 'رسید تفصیل';

  @override
  String get returnDetails => 'واپسی تفصیل';

  @override
  String get noDeliveriesYet => 'ابھی کوئی ڈیلیوری نہیں';

  @override
  String get noReceiptsYet => 'ابھی کوئی رسید نہیں';

  @override
  String shipmentLineCount(String lines, String qty) {
    return '$lines لائنز · $qty مقدار';
  }

  @override
  String deliveredQtyProgress(String delivered, String obligation) {
    return '$delivered / $obligation ڈیلیور';
  }

  @override
  String receivedQtyProgress(String received, String ordered) {
    return '$received / $ordered موصول';
  }

  @override
  String get qtyToReceive => 'وصول مقدار';

  @override
  String get relatedCosts => 'متعلقہ اخراجات';

  @override
  String get addRelatedCost => 'اخراج شامل کریں';

  @override
  String get noRelatedCosts => 'ابھی کوئی متعلقہ اخراج نہیں';

  @override
  String get relatedCostHint =>
      'اس آرڈر کا آپ کا خرچ (مثلاً کورئیر)۔ گاہک بیلنس نہیں بدلتا۔';

  @override
  String get costRecorded => 'اخراج درج ہو گیا';

  @override
  String get deleteRelatedCost => 'اخراج حذف کریں';

  @override
  String get deleteRelatedCostConfirm => 'اس اخراج کو آرڈر سے ہٹائیں؟';

  @override
  String orderLineStockShort(String available) {
    return 'اسٹاک میں صرف $available دستیاب';
  }

  @override
  String get operatingDefaults => 'آپریٹنگ ڈیفالٹس';

  @override
  String get operatingDefaultsHint =>
      'نئی فروخت اور روزمرہ کاموں میں استعمال ہونے والے ڈیفالٹ۔';

  @override
  String get defaultSalesTaxPercent => 'ڈیفالٹ سیلز ٹیکس %';

  @override
  String get defaultSalesTaxPercentHint =>
      'نئی فروخت پر ٹیکس پہلے سے بھرتا ہے۔ رعایت کے بعد آئٹمز کل پر لاگو۔';

  @override
  String get operatingDefaultsSaved => 'آپریٹنگ ڈیفالٹس محفوظ ہو گئے';

  @override
  String get exclusiveBatchLabelsTitle => 'خصوصی بیچ لیبلز';

  @override
  String get exclusiveBatchLabelsHint =>
      'وہ لیبل نشان زد کریں جو AUTO FEFO کھپت یا ریسٹاک میں استعمال نہ ہوں۔ مصنوعات پر پہلے سے استعمال شدہ لیبل منتخب کریں، یا حسبِ ضرورت شامل کریں۔';

  @override
  String get exclusiveBatchLabelsEmpty =>
      'ابھی کوئی بیچ لیبل نہیں۔ بیچ لیبل والا اسٹاک شامل کریں، یا نیچے حسبِ ضرورت لیبل لکھیں۔';

  @override
  String get exclusiveBatchLabelsNoneSelected =>
      'ابھی کوئی خصوصی لیبل منتخب نہیں۔';

  @override
  String get exclusiveBatchLabelsAllSelected =>
      'تمام معلوم بیچ لیبل پہلے سے خصوصی ہیں۔';

  @override
  String get addExclusiveBatchLabel => 'بیچ لیبلز سے شامل کریں';

  @override
  String get addExclusiveBatchLabelCustom => 'حسبِ ضرورت خصوصی لیبل شامل کریں';

  @override
  String get exclusiveBatchLabel => 'خصوصی';

  @override
  String get exclusiveBatchLabelPickerHint =>
      'خصوصی لیبل AUTO کھپت میں نہیں آتے جب تک آپ انہیں واضح طور پر منتخب نہ کریں۔';

  @override
  String get orderReturnItems => 'واپسی آئٹمز';

  @override
  String get recipeInputs => 'ریسیپی ان پٹس';

  @override
  String get recipeOutputs => 'ریسیپی آؤٹ پٹس';

  @override
  String get recipeCharges => 'ریسیپی چارجز';

  @override
  String get productionOrderInputs => 'پیداوار ان پٹس';

  @override
  String get productionOrderOutputs => 'پیداوار آؤٹ پٹس';

  @override
  String get productionOrderCharges => 'پیداوار چارجز';

  @override
  String get productionConsumptions => 'پیداوار کی کھپت';

  @override
  String get catalogItems => 'کیٹلاگ آئٹمز';

  @override
  String get catalogAssignments => 'کیٹلاگ اسائنمنٹس';

  @override
  String get catalogTieredDiscounts => 'کیٹلاگ ڈسکاؤنٹس';

  @override
  String get sellingProducts => 'فروختی مصنوعات';

  @override
  String get sellingProductComponents => 'فروختی مصنوعات کے اجزاء';

  @override
  String get noSellingProductsYet => 'ابھی کوئی فروختی مصنوعات نہیں';

  @override
  String get newSellingProduct => 'نئی فروختی مصنوعات';

  @override
  String get editSellingProduct => 'فروختی مصنوعات میں ترمیم';

  @override
  String get sellingProductSaved => 'فروختی مصنوعات محفوظ ہو گئی';

  @override
  String get sellingProductDeleted => 'فروختی مصنوعات حذف ہو گئی';

  @override
  String get atLeastOneComponent => 'کم از کم ایک جزو شامل کریں';

  @override
  String get sectionComponents => 'اجزا';

  @override
  String get addComponent => 'جزو شامل کریں';

  @override
  String get sellingProductHint =>
      'ورچوئل فروختی آفر یا بنڈل — اپنا اسٹاک نہیں';

  @override
  String get sellingProductUnitHint => 'پہلے جزو سے ڈیفالٹ';

  @override
  String get confirmDeleteSellingProduct => 'یہ فروختی مصنوعات حذف کریں؟';

  @override
  String get expiryDate => 'تاریخِ معیاد';

  @override
  String get orders => 'آرڈرز';

  @override
  String get order => 'آرڈر';

  @override
  String get sale => 'فروخت';

  @override
  String get purchase => 'خریداری';

  @override
  String get customers => 'گاہک';

  @override
  String get customer => 'گاہک';

  @override
  String get suppliers => 'فراہم کنندہ';

  @override
  String get supplier => 'فراہم کنندہ';

  @override
  String get contactRoles => 'کردار';

  @override
  String get contactRolesHint =>
      'کنٹرول کرتا ہے کہ یہ رابطہ فروخت اور خریداری میں کہاں دکھے گا۔';

  @override
  String get contactRoleCustomerHint => 'نئی فروخت کے رابطہ فہرست میں دکھائیں';

  @override
  String get contactRoleSupplierHint =>
      'نئی خریداری کے رابطہ فہرست میں دکھائیں';

  @override
  String get contactRoleRequired =>
      'کم از کم ایک کردار منتخب کریں: گاہک یا فراہم کنندہ';

  @override
  String get taxInvoice => 'ٹیکس انوائس';

  @override
  String get purchaseReceipt => 'خریداری کی رسید';

  @override
  String get billTo => 'بل وصول کنندہ';

  @override
  String get productDescription => 'مصنوعات کی تفصیل';

  @override
  String get qtyShort => 'مقدار';

  @override
  String get rate => 'شرح';

  @override
  String get discShort => 'رعایت';

  @override
  String get total => 'کل';

  @override
  String get tax => 'ٹیکس';

  @override
  String get grandTotal => 'کل رقم';

  @override
  String get termsAndNotes => 'شرائط اور نوٹس';

  @override
  String get thankYouForBusiness => 'آپ کے کاروبار کا شکریہ!';

  @override
  String get clientTaxId => 'کلائنٹ ٹیکس ID';

  @override
  String get packageUnitShort => 'پیکج';

  @override
  String get reconcileInventory => 'انوینٹری کی مطابقت';

  @override
  String get reconciliation => 'مطابقت';

  @override
  String get catalogs => 'کیٹلاگ';

  @override
  String get catalog => 'کیٹلاگ';

  @override
  String get noCatalogsYet => 'ابھی کوئی کیٹلاگ نہیں';

  @override
  String get newCatalog => 'نیا کیٹلاگ';

  @override
  String get editCatalog => 'کیٹلاگ میں ترمیم';

  @override
  String get catalogSaved => 'کیٹلاگ محفوظ ہو گیا';

  @override
  String get catalogDeleted => 'کیٹلاگ حذف ہو گیا';

  @override
  String get confirmDeleteCatalog => 'یہ کیٹلاگ اور اس کی اشیاء حذف کریں؟';

  @override
  String get catalogHint => 'مصنوعات اور فروختی پیشکشوں کی قیمت فہرست';

  @override
  String get defaultCatalog => 'طے شدہ کیٹلاگ';

  @override
  String get setAsDefaultCatalog => 'طے شدہ کیٹلاگ بنائیں';

  @override
  String get catalogDefaultPricing => 'نئے آئٹمز کے لیے طے شدہ قیمت بندی';

  @override
  String get catalogDefaultPricingHint =>
      'آئٹم شامل کرتے وقت طریقہ، فیصد اور فکسڈ رقم پہلے سے بھرتا ہے۔ ہر لائن اپنی کاپی رکھتی ہے۔';

  @override
  String saleUsingCatalog(String catalogName) {
    return 'کیٹلاگ سے قیمتیں: $catalogName';
  }

  @override
  String get saleUsingRetailPrices =>
      'کوئی کیٹلاگ نہیں — مصنوعات کی ریٹیل قیمتیں';

  @override
  String get saleNoActiveCatalog =>
      'اس گاہک کے لیے کوئی فعال کیٹلاگ نہیں۔ گاہک کو کیٹلاگ تفویض کریں، یا بغیر تفویض والا کیٹلاگ استعمال کریں (سب / واک اِن)۔';

  @override
  String get selectCatalog => 'کیٹلاگ منتخب کریں';

  @override
  String get catalogAvailableToAll => 'تمام گاہک / واک اِن';

  @override
  String get saleCatalogLinesInvalidTitle => 'کیٹلاگ آئٹمز کا جائزہ لیں';

  @override
  String saleCatalogLinesInvalidBody(int count) {
    return '$count لائن(ز) حذف شدہ آئٹم یا ختم/حذف شدہ کیٹلاگ کی طرف اشارہ کرتی ہیں۔ آپ محفوظ قیمتوں کے ساتھ آگے بڑھ سکتے ہیں۔';
  }

  @override
  String get saleLineCatalogItemUnavailable => 'کیٹلاگ آئٹم ہٹا دیا گیا';

  @override
  String get saleLineCatalogDeleted => 'کیٹلاگ حذف';

  @override
  String get saleLineCatalogExpired => 'کیٹلاگ ختم';

  @override
  String get discountedUnitPrice => 'رعایت کے بعد یونٹ قیمت';

  @override
  String get editDiscountedUnitPrice => 'رعایت کے بعد یونٹ قیمت ترمیم کریں';

  @override
  String get hideDiscountedUnitPrice => 'رعایت کے بعد یونٹ قیمت ایڈیٹر چھپائیں';

  @override
  String get discountedUnitPriceManualHint =>
      'دستی قیمت — مقدار بدلنے پر یہ یونٹ قیمت کیٹلاگ سے تازہ کرنے تک برقرار رہے گی';

  @override
  String get unitDiscountDetail => 'یونٹ رعایت';

  @override
  String get lineDiscountDetail => 'لائن رعایت';

  @override
  String get lineTotal => 'لائن کل';

  @override
  String get refreshSaleLinePrices => 'کیٹلاگ سے قیمتیں تازہ کریں';

  @override
  String get saleLinePricesRefreshed => 'کیٹلاگ سے قیمتیں تازہ ہو گئیں';

  @override
  String get saleLineCatalogRefreshFailed =>
      'تازہ نہیں ہو سکی — کیٹلاگ آئٹم غائب یا حذف';

  @override
  String get catalogValidUntil => 'میعاد تک';

  @override
  String get expired => 'میعاد ختم';

  @override
  String get expiring => 'میعاد قریب';

  @override
  String get catalogItemsEmpty => 'اس کیٹلاگ میں ابھی کوئی آئٹم نہیں';

  @override
  String get addCatalogItems => 'آئٹمز شامل کریں';

  @override
  String get addFromCatalog => 'کیٹلاگ سے شامل کریں';

  @override
  String get recalculateCatalog => 'قیمتیں دوبارہ حساب کریں';

  @override
  String get recalculateCatalogConfirm =>
      'موجودہ لاگت سے فارمولا پر مبنی فروخت قیمت تازہ کریں؟ دستی قیمتیں (*) چھوڑ دی جائیں گی۔ موجودہ آرڈرز تبدیل نہیں ہوں گے۔';

  @override
  String get refreshManualPriceConfirm =>
      'یہ قیمت دستی طور پر سیٹ کی گئی ہے۔ تازہ کرنے سے فارمولا کا نتیجہ لگے گا۔ جاری رکھیں؟';

  @override
  String get manualCatalogPrice => 'دستی سیٹ قیمت';

  @override
  String get defaultDiscount => 'ڈیفالٹ رعایت';

  @override
  String get defaultDiscountHint => 'جب کوئی مقدار ٹائر نہ ملے تو لاگو';

  @override
  String get catalogDiscountHint =>
      'رعایت آرڈر/کوٹیشن پر فروخت قیمت پر لاگو ہوتی ہے۔ مقدار ٹائر ڈیفالٹ کی جگہ لیتا ہے۔';

  @override
  String get discountType => 'قسم';

  @override
  String get discountTypePercent => 'فیصد';

  @override
  String get discountTypeFixed => 'فی یونٹ مقررہ';

  @override
  String get discountPercent => 'فیصد';

  @override
  String get discountAmount => 'رقم';

  @override
  String get tieredDiscounts => 'مقدار ٹائرز';

  @override
  String get addDiscountTier => 'ٹائر شامل کریں';

  @override
  String get noDiscountTiers => 'کوئی مقدار ٹائر نہیں';

  @override
  String get minQuantity => 'کم از کم مقدار';

  @override
  String recalculateCatalogDone(int updated, int skipped) {
    return '$updated آئٹمز اپڈیٹ ($skipped چھوڑے گئے)';
  }

  @override
  String get pricingApproach => 'قیمت کا طریقہ';

  @override
  String get pricingMarkup => 'لاگت پر مارک اپ';

  @override
  String get pricingMargin => 'فروخت قیمت پر مارجن';

  @override
  String get pricingMarkupThenFixed => 'مارک اپ، پھر مقررہ';

  @override
  String get pricingMarkupThenFixedScenario =>
      'لاگت پر مارک اپ، پھر پیکنگ/ڈیلیوری شامل کریں';

  @override
  String get pricingMarkupThenFixedHint => 'فروخت = لاگت × (1 + %) + مقررہ';

  @override
  String get pricingFixedThenMarkup => 'مقررہ لاگت میں، پھر مارک اپ';

  @override
  String get pricingFixedThenMarkupScenario =>
      'اضافی لاگت میں ڈال کر سب پر مارک اپ';

  @override
  String get pricingFixedThenMarkupHint => 'فروخت = (لاگت + مقررہ) × (1 + %)';

  @override
  String get pricingFixedThenMargin => 'مقررہ لاگت میں، پھر مارجن';

  @override
  String get pricingFixedThenMarginScenario =>
      'فلیٹ فیس کور کریں اور فروخت پر مارجن رکھیں';

  @override
  String get pricingFixedThenMarginHint =>
      'فروخت = (لاگت + مقررہ) ÷ (1 − %)؛ % < 100';

  @override
  String get pricingMarginThenFixed => 'مارجن، پھر مقررہ';

  @override
  String get pricingMarginThenFixedScenario =>
      'لاگت پر مارجن، پھر اضافی منافع شامل کریں';

  @override
  String get pricingMarginThenFixedHint =>
      'فروخت = لاگت ÷ (1 − %) + مقررہ؛ % < 100';

  @override
  String get markupOrMarginPercent => 'فیصد';

  @override
  String get fixedAmount => 'مقررہ رقم';

  @override
  String get sellPrice => 'فروخت قیمت';

  @override
  String get unitCost => 'یونٹ لاگت';

  @override
  String get catalogItemSaved => 'کیٹلاگ آئٹم محفوظ ہو گئی';

  @override
  String get catalogItemDeleted => 'کیٹلاگ آئٹم ہٹا دی گئی';

  @override
  String get confirmDeleteCatalogItem => 'اس آئٹم کو کیٹلاگ سے ہٹائیں؟';

  @override
  String get refreshItemPrice => 'قیمت تازہ کریں';

  @override
  String get editItemPricing => 'قیمت میں ترمیم';

  @override
  String get selectCatalogItems => 'مصنوعات یا فروختی مصنوعات منتخب کریں';

  @override
  String selectedCount(int count) {
    return '$count منتخب';
  }

  @override
  String get applyPricingAndAdd => 'قیمت لگائیں اور شامل کریں';

  @override
  String get catalogImportPriceMode => 'قیمت موڈ';

  @override
  String get catalogImportCopyPrices => 'قیمتیں کاپی کریں';

  @override
  String get catalogImportRecalculate => 'لاگت سے دوبارہ حساب';

  @override
  String get catalogImportConflicts => 'اگر آئٹم پہلے سے موجود ہو';

  @override
  String get catalogImportSkipAll => 'ڈپلیکیٹ چھوڑیں';

  @override
  String get catalogImportReplaceAll => 'ڈپلیکیٹ تبدیل کریں';

  @override
  String catalogImportDone(int added, int replaced, int skipped) {
    return 'شامل $added، تبدیل $replaced، چھوڑے $skipped';
  }

  @override
  String get selectSourceCatalog => 'ماخذ کیٹلاگ منتخب کریں';

  @override
  String get catalogAssignmentsSection => 'تفویض شدہ رابطے';

  @override
  String get assignContact => 'رابطہ تفویض کریں';

  @override
  String get noCatalogAssignments => 'کوئی رابطہ تفویض نہیں';

  @override
  String get catalogAssignmentAdded => 'رابطہ تفویض ہو گیا';

  @override
  String get catalogAssignmentRemoved => 'تفویض ہٹا دی گئی';

  @override
  String get pricingMarkupHint => 'فروخت = لاگت × (1 + %) + مقررہ';

  @override
  String get pricingMarginHint =>
      'فروخت = (لاگت + مقررہ) ÷ (1 − %)؛ % 100 سے کم ہونا چاہیے';

  @override
  String get sales => 'فروخت';

  @override
  String get purchases => 'خریداریاں';

  @override
  String get returns => 'واپسیاں';

  @override
  String get more => 'مزید';

  @override
  String get stock => 'اسٹاک';

  @override
  String get toCollect => 'وصول کرنا';

  @override
  String get toPay => 'ادائیگی';

  @override
  String get sectionDetails => 'تفصیلات';

  @override
  String get sectionPricing => 'قیمتیں';

  @override
  String get sectionPayment => 'ادائیگی';

  @override
  String get sectionDelivery => 'ڈیلیوری';

  @override
  String get sectionStock => 'اسٹاک';

  @override
  String get sectionSummary => 'خلاصہ';

  @override
  String get sectionActions => 'اقدامات';

  @override
  String get noResultsFound => 'کوئی نتیجہ نہیں ملا';

  @override
  String get manage => 'انتظام کریں';

  @override
  String get noSalesYet => 'ابھی تک کوئی فروخت نہیں';

  @override
  String get noPurchasesYet => 'ابھی تک کوئی خریداری نہیں';

  @override
  String get noReturnsYet => 'ابھی تک کوئی واپسی نہیں';

  @override
  String get newSale => 'نئی فروخت';

  @override
  String get newPurchase => 'نئی خریداری';

  @override
  String get newReturn => 'نئی واپسی';

  @override
  String get createHub => 'بنائیں';

  @override
  String get createHubTitle => 'بنائیں';

  @override
  String get createHubDesc => 'فروخت، خریداری، ادائیگی اور مزید';

  @override
  String get createHubOther => 'دیگر';

  @override
  String get createHubCashEntryHint => 'آمدنی یا خرچ';

  @override
  String get createHubPickerHint =>
      'اسے تبدیل کرنے کے لیے مرکزی بٹن کو دیر تک دبائیں';

  @override
  String get comingSoon => 'جلد آ رہا ہے';

  @override
  String get walkInCustomer => 'واک اِن';

  @override
  String get unpaid => 'غیر ادا شدہ';

  @override
  String get partiallyPaid => 'جزوی ادا شدہ';

  @override
  String get refundDue => 'ریفنڈ واجب';

  @override
  String get refundSettled => 'ریفنڈ طے شدہ';

  @override
  String get refundStatus => 'ریفنڈ حیثیت';

  @override
  String get delivered => 'ڈیلیور ہو گیا';

  @override
  String get shipped => 'روانہ کر دیا گیا';

  @override
  String get deliveryPending => 'ڈیلیوری زیر التوا';

  @override
  String get deliveryStatus => 'ڈیلیوری کی حالت';

  @override
  String get paymentStatus => 'ادائیگی کی حالت';

  @override
  String get orderNumber => 'آرڈر نمبر';

  @override
  String get orderDetails => 'آرڈر کی تفصیلات';

  @override
  String get orderNotFound => 'آرڈر نہیں ملا';

  @override
  String get addItem => 'آئٹم شامل کریں';

  @override
  String get selectProduct => 'مصنوعات منتخب کریں';

  @override
  String get selectCatalogItem => 'کیٹلاگ آئٹم منتخب کریں';

  @override
  String selectFromCatalog(String catalogName) {
    return '$catalogName سے منتخب کریں';
  }

  @override
  String get sellingProductOffer => 'آفر';

  @override
  String get noProductsAvailable =>
      'کوئی مصنوعات دستیاب نہیں۔ پہلے مصنوعات شامل کریں۔';

  @override
  String get items => 'آئٹمز';

  @override
  String get quantity => 'مقدار';

  @override
  String get discount => 'رعایت';

  @override
  String get subtotal => 'ذیلی کل';

  @override
  String get taxableAmount => 'قابل ٹیکس رقم';

  @override
  String get paymentNow => 'ابھی ادائیگی';

  @override
  String get payFullAmount => 'مکمل ادائیگی';

  @override
  String get balanceDue => 'واجب الادا رقم';

  @override
  String get showAllContacts => 'تمام رابطے دکھائیں';

  @override
  String get addAtLeastOneItem => 'کم از کم ایک آئٹم شامل کریں';

  @override
  String get selectAccountForPayment =>
      'ادائیگی درج کرنے کے لیے اکاؤنٹ منتخب کریں';

  @override
  String get orderCreated => 'آرڈر کامیابی سے بنایا گیا';

  @override
  String get editOrder => 'آرڈر میں ترمیم کریں';

  @override
  String get editSale => 'فروخت میں ترمیم کریں';

  @override
  String get editPurchase => 'خریداری میں ترمیم کریں';

  @override
  String get orderUpdated => 'آرڈر اپ ڈیٹ ہو گیا';

  @override
  String get orderUpdatedRefundDue =>
      'آرڈر اپ ڈیٹ ہو گیا۔ ادا کی گئی اضافی رقم کی واپسی واجب ہے۔';

  @override
  String get orderEditLocked =>
      'ڈیلیوری یا وصولی شروع ہونے کے بعد اس آرڈر میں مکمل ترمیم نہیں ہو سکتی۔';

  @override
  String get adjustOrderQuantities => 'مقدار درست کریں';

  @override
  String get adjustOrderQuantitiesHint =>
      'مقدار آزادانہ بڑھائی جا سکتی ہے۔ کمی پہلے سے ڈیلیور، وصول یا کلیم شدہ مقدار سے کم نہیں ہو سکتی۔';

  @override
  String get orderQtyBelowFulfilled =>
      'مقدار پوری یا کلیم شدہ مقدار سے کم نہیں ہو سکتی۔';

  @override
  String get alreadyPaid => 'پہلے سے ادا شدہ';

  @override
  String fulfilledQty(String qty) {
    return 'پورا: $qty';
  }

  @override
  String get markDelivered => 'ڈیلیور شدہ کے طور پر نشان زد کریں';

  @override
  String get orderMarkedDelivered => 'آرڈر ڈیلیور شدہ نشان زد ہو گیا';

  @override
  String get inboundFreight => 'داخلی کرایہ';

  @override
  String get importDuty => 'امپورٹ ڈیوٹی';

  @override
  String get landedCostHint =>
      'اختیاری۔ اس رسید کی انوینٹری یونٹ لاگت میں شامل ہوگا۔';

  @override
  String get receiveShipment => 'شپمنٹ وصول کریں';

  @override
  String get shareInvoice => 'انوائس شیئر کریں';

  @override
  String get cancelOrder => 'آرڈر منسوخ کریں';

  @override
  String get confirmCancelOrder =>
      'کیا آپ واقعی اس آرڈر کو منسوخ کرنا چاہتے ہیں؟ اسے واپس نہیں کیا جا سکتا۔';

  @override
  String get orderCancelledSuccessfully => 'آرڈر کامیابی سے منسوخ کر دیا گیا';

  @override
  String get paymentRecorded => 'ادائیگی کامیابی سے درج ہو گئی';

  @override
  String get collectPayment => 'ادائیگی وصول کریں';

  @override
  String get payToSupplier => 'فراہم کنندہ کو ادائیگی کریں';

  @override
  String get fieldRequired => 'یہ فیلڈ ضروری ہے';

  @override
  String get invalidNumber => 'درست نمبر درج کریں';

  @override
  String get addProduct => 'مصنوعات شامل کریں';

  @override
  String get editProduct => 'مصنوعات میں ترمیم کریں';

  @override
  String get productName => 'مصنوعات کا نام';

  @override
  String get noProductsYet => 'ابھی تک کوئی مصنوعات نہیں';

  @override
  String get lowStock => 'کم اسٹاک';

  @override
  String stockLabel(String quantity) {
    return 'اسٹاک: $quantity';
  }

  @override
  String get deleteProduct => 'مصنوعات حذف کریں';

  @override
  String deleteProductConfirm(String name) {
    return 'کیا آپ واقعی $name کو حذف کرنا چاہتے ہیں؟';
  }

  @override
  String get productDeleted => 'مصنوعات کامیابی سے حذف ہو گئی';

  @override
  String get productSaved => 'مصنوعات کامیابی سے محفوظ ہو گئی';

  @override
  String get sku => 'ایس کے یو';

  @override
  String get scanSkuTitle => 'SKU اسکین کریں';

  @override
  String get scanSkuHint => 'کیمرہ بارکوڈ یا QR کوڈ پر لگائیں';

  @override
  String get scanSkuTorch => 'ٹارچ';

  @override
  String get scanSkuUnavailable =>
      'بارکوڈ اسکیننگ فون پر دستیاب ہے۔ یہاں SKU دستی درج کریں۔';

  @override
  String get scanSkuReplaceConfirm => 'موجودہ SKU کو اسکین شدہ کوڈ سے بدلیں؟';

  @override
  String get scanSkuTooltip => 'بارکوڈ یا QR اسکین کریں';

  @override
  String get unit => 'یونٹ';

  @override
  String get purchasePrice => 'خریداری قیمت';

  @override
  String get retailPrice => 'خوردہ قیمت';

  @override
  String get wholesalePrice => 'تھوک قیمت';

  @override
  String get stockQuantity => 'اسٹاک کی مقدار';

  @override
  String get openingStock => 'ابتدائی اسٹاک';

  @override
  String get currentStock => 'موجودہ اسٹاک';

  @override
  String get currentStockHint => 'خرید، فروخت اور اسٹاک ایڈجسٹمنٹ سے منظم';

  @override
  String get productMasterHint =>
      'صرف شناخت — اسٹاک لاٹس/خرید سے؛ قیمتیں بعد میں کیٹلاگ سے';

  @override
  String get productStockManagedElsewhere =>
      'موجودہ اسٹاک لاٹس اور خرید رسیدوں سے آتا ہے';

  @override
  String get minStockAlert => 'کم از کم اسٹاک الرٹ';

  @override
  String get isServiceProduct => 'یہ ایک سروس ہے (اسٹاک ٹریکنگ نہیں)';

  @override
  String get serviceProduct => 'سروس';

  @override
  String get serviceUnitCost => 'یونٹ لاگت';

  @override
  String get serviceUnitCostHint =>
      'نئی فروخت کے لیے ڈیفالٹ لاگت۔ پرانے آرڈرز اپنی COGS رکھتے ہیں۔';

  @override
  String get lineUnitCost => 'یونٹ لاگت (COGS)';

  @override
  String get sectionCosting => 'لاگت';

  @override
  String get productionOrders => 'پیداوار';

  @override
  String get productionOrder => 'پیداوار آرڈر';

  @override
  String get newProductionOrder => 'نئی پیداوار';

  @override
  String get recipes => 'ریسیپیز';

  @override
  String get recipe => 'ریسیپی';

  @override
  String get newRecipe => 'نئی ریسیپی';

  @override
  String get editRecipe => 'ریسیپی میں ترمیم';

  @override
  String get noRecipesYet => 'ابھی کوئی ریسیپی نہیں';

  @override
  String get recipeName => 'ریسیپی کا نام';

  @override
  String get recipeSaved => 'ریسیپی محفوظ ہو گئی';

  @override
  String get recipeDeleted => 'ریسیپی حذف ہو گئی';

  @override
  String get produceFromRecipe => 'تیار کریں';

  @override
  String get scaleFactor => 'بیچ / اسکیل';

  @override
  String get scaleFactorHint => 'ریسیپی مقدار کو ضرب دیں (مثلاً 2 = دوگنا بیچ)';

  @override
  String get applyScale => 'اسکیل لگائیں';

  @override
  String get scaleAdjustHint =>
      'لنکڈ ریسیپی ہو تو ریسیپی × اسکیل سے لائنز ری سیٹ؛ ورنہ موجودہ مقدار اسکیل ہوتی ہے';

  @override
  String get productionFromRecipe => 'ریسیپی سے پیداوار';

  @override
  String get adhocProduction => 'خالی آرڈر';

  @override
  String recipeScaledNote(String scale, String recipe) {
    return '$recipe سے ×$scale اسکیل';
  }

  @override
  String get noProductionOrdersYet => 'ابھی کوئی پیداوار آرڈر نہیں';

  @override
  String get productionDraft => 'ڈرافٹ';

  @override
  String get productionCompleted => 'مکمل';

  @override
  String get productionCancelled => 'منسوخ';

  @override
  String get sectionInputs => 'ان پٹ';

  @override
  String get sectionOutputs => 'آؤٹ پٹ';

  @override
  String get sectionCharges => 'دیگر اخراجات';

  @override
  String get addInput => 'ان پٹ شامل کریں';

  @override
  String get addOutput => 'آؤٹ پٹ شامل کریں';

  @override
  String get addCharge => 'اخراجات شامل کریں';

  @override
  String get consumeModeAuto => 'آٹو (تمام لاٹس)';

  @override
  String get consumeModeAutoShort => 'آٹو';

  @override
  String get consumeModeBatch => 'بیچ';

  @override
  String get selectBatch => 'بیچ لیبل منتخب کریں';

  @override
  String get costWeight => 'لاگت کا حصہ';

  @override
  String get costWeightHint => 'آؤٹ پٹس میں کل لاگت تقسیم کرنے کا نسبتی وزن';

  @override
  String get plannedQty => 'منصوبہ مقدار';

  @override
  String get chargeDescription => 'اخراجات کی تفصیل';

  @override
  String get completeProduction => 'پیداوار مکمل کریں';

  @override
  String get completeProductionConfirm =>
      'اسٹاک استعمال ہوگا اور آؤٹ پٹ لاٹس بنیں گے۔ جاری رکھیں؟';

  @override
  String get productionCompletedToast => 'پیداوار مکمل ہو گئی';

  @override
  String get productionSaved => 'پیداوار آرڈر محفوظ ہو گیا';

  @override
  String get productionCancelledToast => 'پیداوار منسوخ ہو گئی';

  @override
  String get insufficientStockToComplete => 'مکمل کرنے کے لیے کافی اسٹاک نہیں';

  @override
  String get cancelProduction => 'آرڈر منسوخ کریں';

  @override
  String get editProductionOrder => 'پیداوار میں ترمیم';

  @override
  String get productionDate => 'پیداوار کی تاریخ';

  @override
  String get outputBatchNumber => 'آؤٹ پٹ بیچ لیبل';

  @override
  String get atLeastOneInput => 'کم از کم ایک ان پٹ شامل کریں';

  @override
  String get atLeastOneOutput => 'کم از کم ایک آؤٹ پٹ شامل کریں';

  @override
  String get stockAvailable => 'دستیاب';

  @override
  String get stockAfterComplete => 'مکمل کے بعد';

  @override
  String get stockRequired => 'درکار';

  @override
  String get stockRemaining => 'باقی اسٹاک';

  @override
  String get estimatedUnitCost => 'تخمینی یونٹ لاگت';

  @override
  String get productionCostSummary => 'لاگت کا خلاصہ';

  @override
  String get materialCost => 'مواد کی لاگت';

  @override
  String get totalProductionCost => 'کل لاگت';

  @override
  String get inputsRequired => 'درکار ان پٹ';

  @override
  String get outputsProduced => 'آؤٹ پٹ';

  @override
  String get productDetails => 'پروڈکٹ تفصیلات';

  @override
  String get onHandStock => 'دستیاب اسٹاک';

  @override
  String get openLots => 'کھلے لاٹس';

  @override
  String get inventoryValue => 'انوینٹری ویلیو';

  @override
  String get avgUnitCost => 'اوسط یونٹ لاگت';

  @override
  String get consumedStock => 'استعمال شدہ';

  @override
  String get consumedValue => 'استعمال شدہ قیمت';

  @override
  String get lotsSection => 'لاٹس';

  @override
  String get noLotsYet => 'ابھی کوئی لاٹ نہیں';

  @override
  String get noOpenLots => 'کوئی کھلا لاٹ نہیں';

  @override
  String get addManualLot => 'مینوئل لاٹ شامل کریں';

  @override
  String get manualLotSaved => 'لاٹ کامیابی سے شامل ہو گیا';

  @override
  String get editManualLot => 'مینوئل لاٹ میں ترمیم';

  @override
  String get manualLotUpdated => 'لاٹ کامیابی سے اپڈیٹ ہو گیا';

  @override
  String get changeLotBatch => 'بیچ لیبل تبدیل کریں';

  @override
  String get lotBatchUpdated => 'بیچ لیبل اپڈیٹ ہو گیا';

  @override
  String get changeLotBatchHint =>
      'اس لاٹ کو اپنے کاروبار کی تنظیم کے لیے دوسرے بیچ لیبل میں لے جائیں (جیسے short-expiry)۔ اسٹاک مقدار اور لاگت وہی رہیں گی۔';

  @override
  String get manualLotCostSplitHint =>
      'یہ لاٹ جزوی طور پر استعمال ہو چکا ہے۔ یونٹ لاگت بدلنے پر باقی مقدار نئے لاٹ میں چلی جائے گی۔';

  @override
  String consumedQtyHint(String quantity) {
    return 'پہلے سے استعمال شدہ: $quantity';
  }

  @override
  String get lotTypeOpening => 'اوپننگ';

  @override
  String get lotTypeProduction => 'پروڈکشن';

  @override
  String get lotTypeAdjustment => 'ایڈجسٹمنٹ';

  @override
  String get lotTypePurchase => 'خرید';

  @override
  String get purchaseLotTitle => 'خرید لاٹ';

  @override
  String get lotRemaining => 'باقی';

  @override
  String get lotConsumed => 'استعمال شدہ';

  @override
  String get lotTotal => 'کل';

  @override
  String lotsUnitHint(String unit) {
    return 'مقدار $unit میں';
  }

  @override
  String get lotInventoryCost => 'ویلیو';

  @override
  String get lotUnitCost => 'یونٹ لاگت';

  @override
  String get lotBatchNumber => 'بیچ لیبل';

  @override
  String get lotDescription => 'تفصیل';

  @override
  String get lotDescriptionHint => 'اس لاٹ کے لیے اختیاری نوٹس';

  @override
  String productionLotDescription(String number) {
    return 'پیداوار $number سے';
  }

  @override
  String productionLotDescriptionWithRecipe(
      String number, String recipe, String scale) {
    return 'پیداوار $number سے ($recipe ×$scale)';
  }

  @override
  String get lotExpiry => 'میعاد';

  @override
  String get lotManufacture => 'تیاری';

  @override
  String get lotQuantity => 'مقدار';

  @override
  String get lotFilterOpen => 'کھلے';

  @override
  String get lotFilterAll => 'سب';

  @override
  String get lotFilterConsumed => 'ختم';

  @override
  String get viewPurchaseOrder => 'خرید آرڈر دیکھیں';

  @override
  String receivedOn(String date) {
    return 'وصولی کی تاریخ: $date';
  }

  @override
  String fromSupplier(String name) {
    return '$name سے';
  }

  @override
  String get serviceNoStockHint => 'سروسز میں اسٹاک یا لاٹ ٹریک نہیں ہوتے';

  @override
  String minStockLabel(String quantity) {
    return 'کم از کم الرٹ: $quantity';
  }

  @override
  String ofTotalQty(String quantity) {
    return '$quantity میں سے';
  }

  @override
  String get selectLotType => 'لاٹ کی قسم';

  @override
  String get effectiveCostLabel => 'یونٹ لاگت';

  @override
  String lotsInBatch(int count) {
    return '$count لاٹس';
  }

  @override
  String get refresh => 'تازہ کریں';

  @override
  String get appTitle => 'فلوکاروبار';

  @override
  String get backgroundActivityStarted => 'سرگرمی پس منظر میں شروع ہوگئی';

  @override
  String get backgroundBackupStarted => 'بیک اپ پس منظر میں شروع ہو گیا';

  @override
  String get backgroundCloudClearStarted =>
      'کلاؤڈ ڈیٹا کی صفائی پس منظر میں شروع ہوگئی';

  @override
  String get sourceLabel => 'ماخذ';

  @override
  String get targetLabel => 'ہدف';

  @override
  String get limitLabel => 'حد';

  @override
  String get leftLabel => 'باقی';

  @override
  String get needed => 'مطلوبہ';

  @override
  String get surplus => 'اضافی';

  @override
  String cloudBackupsFor(String name) {
    return '$name کے بیک اپ';
  }

  @override
  String get bulkImport => 'بلک امپورٹ';

  @override
  String get open => 'کھولیں';

  @override
  String get pasteFromClipboard => 'کلپ بورڈ سے پیسٹ کریں';

  @override
  String get pickCsvFile => 'CSV فائل منتخب کریں';

  @override
  String get importSettings => 'امپورٹ سیٹنگز';

  @override
  String get separator => 'علیحدگی کار';

  @override
  String get tab => 'ٹیب';

  @override
  String get comma => 'کاما';

  @override
  String get semicolon => 'سیمی کولن';

  @override
  String get pipe => 'پائپ';

  @override
  String get dateFormat => 'تاریخ کا فارمیٹ';

  @override
  String get hasHeader => 'ہیڈر موجود ہے';

  @override
  String get columnMapping => 'کالم میپنگ';

  @override
  String get defaultValues => 'ڈیفالٹ اقدار';

  @override
  String get preview => 'پیش نظارہ';

  @override
  String get selected => 'منتخب شدہ';

  @override
  String importedSuccessfully(int count) {
    return '$count ٹرانزیکشنز کامیابی سے امپورٹ ہو گئیں';
  }

  @override
  String get paste => 'پیسٹ کریں';

  @override
  String get import => 'امپورٹ';

  @override
  String get export => 'ایکسپورٹ';

  @override
  String get cashbooks => 'کاروبار';

  @override
  String get transactions => 'لین دین';

  @override
  String get settings => 'سیٹنگز';

  @override
  String get totalBalance => 'کل بیلنس';

  @override
  String get income => 'آمدنی';

  @override
  String get expense => 'خرچہ';

  @override
  String get addTransaction => 'لین دین شامل کریں';

  @override
  String get editTransaction => 'لین دین میں ترمیم کریں';

  @override
  String get scheduleCreated => 'شیڈول کامیابی سے تیار ہو گیا';

  @override
  String get scheduleDetails => 'شیڈول کی تفصیلات';

  @override
  String get frequency => 'تعدد';

  @override
  String get relationship => 'تعلق';

  @override
  String get days => 'دن';

  @override
  String get lastGenerated => 'آخری بار تیار کیا گیا';

  @override
  String get editSchedule => 'شیڈول میں ترمیم کریں';

  @override
  String get deleteSchedule => 'شیڈول حذف کریں';

  @override
  String get deleteScheduleConfirmation =>
      'کیا آپ واقعی اس شیڈول کو حذف کرنا چاہتے ہیں؟ اس سے اس شیڈول کے تمام مستقبل کے خودکار لین دین بند ہو جائیں گے۔';

  @override
  String get transactionUpdated => 'لین دین کامیابی سے اپ ڈیٹ ہو گیا';

  @override
  String get updated => 'اپ ڈیٹ کیا گیا';

  @override
  String get markAsReviewed => 'بطور جائزہ نشان زد کریں';

  @override
  String get transactionMarkedAsReviewed => 'لین دین کا جائزہ مکمل ہو گیا';

  @override
  String get updateTransaction => 'لین دین اپ ڈیٹ کریں';

  @override
  String get amount => 'رقم';

  @override
  String get category => 'زمرہ';

  @override
  String get date => 'تاریخ';

  @override
  String get description => 'تفصیل';

  @override
  String get save => 'محفوظ کریں';

  @override
  String get cancel => 'منسوخ کریں';

  @override
  String get delete => 'حذف کریں';

  @override
  String get payable => 'قابل ادائیگی';

  @override
  String get syncSchedule => 'بے کار سنک';

  @override
  String get noIdleSync => 'بے کار سنک نہیں';

  @override
  String autoSyncBadge(String interval) {
    return 'آٹو: ${interval}h';
  }

  @override
  String createdLabel(String date) {
    return 'تخلیق شدہ: $date';
  }

  @override
  String get defaultPremiumPrice => 'Rs. 2500';

  @override
  String errorOccurred(String error) {
    return 'غلطی: $error';
  }

  @override
  String get noDataForTrends => 'رجحانات کے لیے کوئی ڈیٹا نہیں ہے';

  @override
  String get cancelled => 'منسوخ کر دیا گیا';

  @override
  String minutesAgo(int minutes) {
    return '$minutes منٹ پہلے';
  }

  @override
  String hoursAgo(int hours) {
    return '$hours گھنٹے پہلے';
  }

  @override
  String daysAgo(int days) {
    return '$days دن پہلے';
  }

  @override
  String sample(String sample) {
    return 'نمونہ: $sample';
  }

  @override
  String positiveAmount(String amount) {
    return 'مثبت: $amount';
  }

  @override
  String negativeAmount(String amount) {
    return 'منفی: $amount';
  }

  @override
  String themeSet(String name) {
    return 'تھیم $name پر سیٹ کر دی گئی';
  }

  @override
  String languageChanged(String name) {
    return 'زبان تبدیل کر کے $name کر دی گئی';
  }

  @override
  String lastBackupAt(String time) {
    return 'آخری بیک اپ: $time';
  }

  @override
  String restoreFailed(String error) {
    return 'بحالی ناکام ہو گئی: $error';
  }

  @override
  String errorSaving(String error) {
    return 'محفوظ کرنے میں غلطی: $error';
  }

  @override
  String errorSharing(String error) {
    return 'شیئر کرنے میں غلطی: $error';
  }

  @override
  String errorExporting(String error) {
    return 'ایکسپورٹ کرنے میں غلطی: $error';
  }

  @override
  String exportSavedTo(String path) {
    return 'ایکسپورٹ $path میں محفوظ ہو گیا';
  }

  @override
  String notificationTitlePrefix(String title) {
    return 'اطلاع: $title';
  }

  @override
  String errorDeletingTransaction(String error) {
    return 'لین دین حذف کرنے میں غلطی: $error';
  }

  @override
  String noTypeCategories(String type) {
    return 'کوئی $type زمرہ جات نہیں ہیں';
  }

  @override
  String deleteCashbookMessage(String name) {
    return 'کیا آپ واقعی \"$name\" کو حذف کرنا چاہتے ہیں؟ یہ اس کاروبار سے وابستہ تمام ڈیٹا کو مستقل طور پر حذف کر دے گا۔';
  }

  @override
  String currencySetTo(String name) {
    return 'کرنسی $name پر سیٹ کر دی گئی';
  }

  @override
  String confirmDelete(String item) {
    return 'کیا آپ واقعی اس $item کو حذف کرنا چاہتے ہیں؟';
  }

  @override
  String get search => 'تلاش کریں';

  @override
  String get searchTransactions => 'Search transactions...';

  @override
  String get recentSearches => 'حالیہ تلاشیں';

  @override
  String get renameSearch => 'تلاش کا نام تبدیل کریں';

  @override
  String get enterNewName => 'نیا نام درج کریں';

  @override
  String get rename => 'نام تبدیل کریں';

  @override
  String get noTransactions => 'کوئی لین دین نہیں ملا';

  @override
  String get selectCategory => 'زمرہ منتخب کریں';

  @override
  String get all => 'تمام';

  @override
  String get today => 'آج';

  @override
  String get yesterday => 'کل';

  @override
  String get thisMonth => 'اس ماہ';

  @override
  String get lastMonth => 'گزشتہ ماہ';

  @override
  String get customRange => 'حسب ضرورت حد';

  @override
  String get currency => 'کرنسی';

  @override
  String get language => 'زبان';

  @override
  String get theme => 'تھیم';

  @override
  String get light => 'لائٹ';

  @override
  String get dark => 'ڈارک';

  @override
  String get system => 'سسٹم';

  @override
  String get hindi => 'ہندی';

  @override
  String get english => 'انگریزی';

  @override
  String get urdu => 'اردو';

  @override
  String get cashbookName => 'کاروبار کا نام';

  @override
  String get createCashbook => 'کاروبار بنائیں';

  @override
  String get editCashbook => 'کاروبار میں ترمیم کریں';

  @override
  String get deleteCashbook => 'کاروبار حذف کریں';

  @override
  String get cashbookDeleted => 'کاروبار کامیابی سے حذف کر دیا گیا';

  @override
  String get cashbookAdded => 'کاروبار کامیابی سے شامل کر دیا گیا';

  @override
  String get cashbookUpdated => 'کاروبار کامیابی سے اپ ڈیٹ کر دیا گیا';

  @override
  String get pleaseEnterName => 'براہ کرم نام درج کریں';

  @override
  String get copyPreferences => 'ترجیحات کاپی کریں';

  @override
  String get copyPreferencesFrom => 'ترجیحات یہاں سے کاپی کریں';

  @override
  String get copyPreferencesSubtitle =>
      'زمرہ جات اور ترجیحات منتخب کردہ کاروبار سے کاپی کی جائیں گی۔';

  @override
  String get none => 'کوئی نہیں';

  @override
  String get howMuch => 'کتنی رقم؟';

  @override
  String get amountHint => '0.00';

  @override
  String get pleaseEnterAmount => 'براہ کرم رقم درج کریں';

  @override
  String get pleaseEnterValidNumber => 'براہ کرم درست نمبر درج کریں';

  @override
  String get amountGreaterThanZero => 'رقم 0 سے زیادہ ہونی چاہیے';

  @override
  String get contact => 'رابطہ';

  @override
  String get selectContact => 'رابطہ منتخب کریں';

  @override
  String get addNew => 'نیا شامل کریں';

  @override
  String get descriptionHint => 'مثلاً دوپہر کے کھانے کے پیسے';

  @override
  String get premiumFeature => 'پریمیم فیچر';

  @override
  String get premiumRequired => 'اس فیچر کے لیے پریمیم سبسکرپشن درکار ہے۔';

  @override
  String get getPremium => 'پریمیم حاصل کریں';

  @override
  String switchedToCashbook(String name) {
    return '$name پر منتقل ہو گئے';
  }

  @override
  String get categoryFood => 'خوراک';

  @override
  String get categoryTransport => 'نقل و حمل';

  @override
  String get categoryShopping => 'شاپنگ';

  @override
  String get categoryBills => 'بل';

  @override
  String get categoryEntertainment => 'تفریح';

  @override
  String get categoryHealth => 'صحت';

  @override
  String get categorySalary => 'تنخواہ';

  @override
  String get categoryBusiness => 'کاروبار';

  @override
  String get categoryInvestment => 'سرمایہ کاری';

  @override
  String get categoryRent => 'کرایہ';

  @override
  String get categoryOther => 'دیگر';

  @override
  String get statusPending => 'زیر التواء';

  @override
  String get statusCompleted => 'مکمل ہو گیا';

  @override
  String get statusCancelled => 'منسوخ کر دیا گیا';

  @override
  String get receivables => 'وصولی';

  @override
  String get pending => 'زیر التوا';

  @override
  String get overdue => 'واجب الادا تاریخ گزر گئی';

  @override
  String get receivedLabel => 'وصول شدہ';

  @override
  String get generateDummyReceivables => '100 فرضی وصولیاں بنائیں';

  @override
  String dummyGenerated(int count) {
    return '$count فرضی اشیاء بنائی گئیں';
  }

  @override
  String get errorLoadingReceivables => 'وصولیاں لوڈ کرنے میں غلطی';

  @override
  String get retry => 'دوبارہ کوشش کریں';

  @override
  String get noPendingReceivables => 'کوئی زیر التواء وصولی نہیں ہے';

  @override
  String get noOverdueReceivables => 'کوئی واجب الادا وصولی نہیں ہے';

  @override
  String get noReceivedPayments => 'کوئی وصول شدہ ادائیگی نہیں ہے';

  @override
  String get addReceivableSubtitle =>
      'اپنی واجب الادا رقم کو ٹریک کرنے کے لیے وصولی شامل کریں';

  @override
  String get receivablesUpToDate => 'تمام وصولیاں اپ ٹو ڈیٹ ہیں';

  @override
  String get markReceivedSubtitle =>
      'زیر التواء وصولیوں کو وصول شدہ کے طور پر نشان زد کریں';

  @override
  String get noMoreItems => 'مزید اشیاء نہیں ہیں';

  @override
  String get receivableDeleted => 'وصولی حذف کر دی گئی';

  @override
  String get unknown => 'نامعلوم';

  @override
  String dueAt(String date) {
    return 'واجب الادا: $date';
  }

  @override
  String get receivable => 'وصولی';

  @override
  String get addReceivable => 'وصولی شامل کریں';

  @override
  String get receivableIntentTitle => 'آپ اسے کیسے ریکارڈ کرنا چاہیں گے؟';

  @override
  String receivableIntentBoughtForContact(String contact) {
    return 'آپ نے $contact کے لیے کچھ خریدا۔ وہ آپ کو واپس ادا کریں گے۔';
  }

  @override
  String receivableIntentServicesAmount(String amount, String contact) {
    return '$contact آپ کو آپ کی خدمات کے بدلے $amount ادا کریں گے۔';
  }

  @override
  String get receivableIntentJustRecord => 'بس ایک وصولی بنائیں';

  @override
  String get receivableAlreadyImported =>
      'یہ وصولی پہلے ہی درآمد کی جا چکی ہے۔';

  @override
  String get pleaseSelectContact => 'براہ کرم ایک رابطہ منتخب کریں';

  @override
  String get receivableAdded => 'وصولی کامیابی سے شامل ہو گئی';

  @override
  String get share => 'شیئر کریں';

  @override
  String get dueDateOptional => 'واجب الادا تاریخ (اختیاری)';

  @override
  String get notSet => 'سیٹ نہیں ہے';

  @override
  String get autoCreateIncome => 'خودکار طور پر آمدنی بنائیں';

  @override
  String get autoCreateIncomeSubtitle =>
      'وصول شدہ کے طور پر نشان زد ہونے پر آمدنی کے طور پر ریکارڈ کریں';

  @override
  String get receivableNotFound => 'وصولی نہیں ملی';

  @override
  String get receivableUpdated => 'وصولی کامیابی سے اپ ڈیٹ ہو گئی';

  @override
  String get editReceivable => 'وصولی میں ترمیم کریں';

  @override
  String get receivableDetails => 'وصولی کی تفصیلات';

  @override
  String get edit => 'ترمیم کریں';

  @override
  String get editDescription => 'تفصیل میں ترمیم کریں';

  @override
  String get receivablePending => 'وصولی (زیر التواء)';

  @override
  String get dueDate => 'واجب الادا تاریخ';

  @override
  String get linkedTransaction => 'منسلک لین دین';

  @override
  String get markAsReceived => 'وصول کریں';

  @override
  String get deleteReceivableTitle => 'وصولی حذف کریں';

  @override
  String get deleteReceivableMessage =>
      'کیا آپ واقعی اس وصولی کو حذف کرنا چاہتے ہیں؟ اس عمل کو واپس نہیں لیا جا سکتا۔';

  @override
  String get markedAsReceived => 'وصول شدہ کے طور پر نشان زد کر دیا گیا';

  @override
  String get informContactSettlement =>
      'وصولی وصول شدہ کے طور پر نشان زد کر دی گئی۔ رابطہ کو مطلع کریں؟';

  @override
  String addContactWithName(String name) {
    return '$name شامل کریں';
  }

  @override
  String get payables => 'واجب الادا';

  @override
  String get generateDummyPayables => '100 فرضی واجبات بنائیں';

  @override
  String get dummyPayablesGenerated => '100 فرضی واجبات بنائی گئیں';

  @override
  String get errorLoadingPayables => 'واجبات لوڈ کرنے میں غلطی';

  @override
  String get noPendingPayables => 'کوئی زیر التواء واجبات نہیں ہے';

  @override
  String get noOverduePayables => 'کوئی واجب الادا ادائیگی نہیں ہے';

  @override
  String get noPaidBills => 'کوئی ادا شدہ بل نہیں ہے';

  @override
  String get addPayableSubtitle =>
      'اپنی واجب الادا رقم کو ٹریک کرنے کے لیے ادائیگی شامل کریں';

  @override
  String get allPayablesUpToDate => 'تمام واجبات اپ ٹو ڈیٹ ہیں';

  @override
  String get markPendingAsPaidSubtitle =>
      'زیر التواء واجبات کو ادا شدہ کے طور پر نشان زد کریں';

  @override
  String get noMorePayables => 'مزید واجبات نہیں ہیں';

  @override
  String get payableDeleted => 'واجب الادا حذف کر دیا گیا';

  @override
  String get payableAlreadyImported =>
      'یہ واجب الادا پہلے ہی درآمد کیا جا چکا ہے۔';

  @override
  String get payableAdded => 'واجب الادا کامیابی سے شامل ہو گیا';

  @override
  String get addPayable => 'واجب الادا شامل کریں';

  @override
  String get payableIntentTitle => 'آپ اسے کیسے ریکارڈ کرنا چاہیں گے؟';

  @override
  String payableIntentContactBoughtForYou(String contact) {
    return '$contact نے آپ کی طرف سے کچھ خریدا۔';
  }

  @override
  String payableIntentBorrowedFrom(String amount, String contact) {
    return 'آپ نے $contact سے $amount ادھار لیا۔';
  }

  @override
  String get payableIntentJustRecord => 'بس ایک واجب الادا بنائیں';

  @override
  String get editPayable => 'واجب الادا میں ترمیم کریں';

  @override
  String get payableNotFound => 'واجب الادا نہیں ملا';

  @override
  String get payableDataNotLoaded => 'واجب الادا ڈیٹا لوڈ نہیں ہوا';

  @override
  String get payableUpdated => 'واجب الادا کامیابی سے اپ ڈیٹ ہو گیا';

  @override
  String get updatePayable => 'واجب الادا اپ ڈیٹ کریں';

  @override
  String get payableDetails => 'واجب الادا تفصیلات';

  @override
  String get payablePending => 'واجب الادا (زیر التواء)';

  @override
  String get paid => 'ادا کیا';

  @override
  String get markAsPaid => 'ادا کریں';

  @override
  String get deletePayableTitle => 'واجب الادا حذف کریں';

  @override
  String get deletePayableMessage =>
      'کیا آپ واقعی اس واجب الادا کو حذف کرنا چاہتے ہیں؟ اس عمل کو واپس نہیں لیا جا سکتا۔';

  @override
  String get markedAsPaid => 'ادا شدہ کے طور پر نشان زد کر دیا گیا';

  @override
  String get informContactSettlementPayable =>
      'واجب الادا رقم کی ادائیگی نشان زد کر دی گئی۔ رابطہ کو مطلع کریں؟';

  @override
  String get autoCreateExpense => 'خودکار طور پر خرچہ بنائیں';

  @override
  String get autoCreateExpenseSubtitle =>
      'ادا شدہ کے طور پر نشان زد ہونے پر خرچے کے طور پر ریکارڈ کریں';

  @override
  String get appRefreshLanguage =>
      'نئی زبان لاگو کرنے کے لیے ایپ ری فریش ہو جائے گی';

  @override
  String get connectGoogleDrive => 'Google Drive منسلک کریں';

  @override
  String get cloudBackupAccount => 'کلاؤڈ بیک اپ اکاؤنٹ';

  @override
  String get autofillFromGoogle => 'گوگل سے خودکار پُر کریں';

  @override
  String get profile => 'پروفائل';

  @override
  String get changePhoto => 'فوٹو تبدیل کریں';

  @override
  String get photoUploadComingSoon => 'فوٹو اپ لوڈ کی سہولت جلد آ رہی ہے!';

  @override
  String get name => 'نام';

  @override
  String get enterName => 'اپنا نام درج کریں';

  @override
  String get email => 'ای میل';

  @override
  String get enterEmail => 'اپنا ای میل درج کریں';

  @override
  String get enterValidEmail => 'براہ کرم درست ای میل درج کریں';

  @override
  String get phoneNumber => 'فون نمبر';

  @override
  String get enterPhoneNumber => 'اپنا فون نمبر درج کریں';

  @override
  String get address => 'پتہ';

  @override
  String get enterAddress => 'اپنا پتہ درج کریں';

  @override
  String get preferences => 'ترجیحات';

  @override
  String get saveProfile => 'پروفائل محفوظ کریں';

  @override
  String get profileUpdated => 'پروفائل کامیابی سے اپ ڈیٹ ہو گیا';

  @override
  String get invoiceBrandingSection => 'انوائس اور کاروبار';

  @override
  String get invoiceBrandingHint => 'انوائس اور شیئر شدہ PDF پر دکھے گا';

  @override
  String get companyName => 'کمپنی کا نام';

  @override
  String get enterCompanyName => 'کمپنی یا کاروبار کا نام درج کریں';

  @override
  String get companyLogo => 'کمپنی لوگو';

  @override
  String get changeCompanyLogo => 'لوگو تبدیل کریں';

  @override
  String get removeCompanyLogo => 'لوگو ہٹائیں';

  @override
  String get companyLogoHint => 'PNG یا JPG، انوائس پر استعمال';

  @override
  String get businessTaxId => 'ٹیکس ID (GSTIN / VAT)';

  @override
  String get enterBusinessTaxId => 'اختیاری ٹیکس رجسٹریشن نمبر';

  @override
  String get defaultInvoiceNotes => 'ڈیفالٹ انوائس نوٹس';

  @override
  String get enterDefaultInvoiceNotes => 'انوائس پر شکریہ یا شرائط';

  @override
  String get selectDateFormat => 'تاریخ کا فارمیٹ منتخب کریں';

  @override
  String get customFormat => 'حسب ضرورت فارمیٹ';

  @override
  String get enterCustomDateFormat => 'اپنا تاریخ کا فارمیٹ پیٹرن درج کریں';

  @override
  String get customDateFormat => 'حسب ضرورت تاریخ کا فارمیٹ';

  @override
  String get formatPattern => 'فارمیٹ پیٹرن';

  @override
  String get dateFormatInstructions =>
      'معیاری ICU پیٹرن استعمال کریں جیسے:\ndd: دن, MM: مہینہ, yyyy: سال\nMMM: مختصر مہینہ, EEEE: مکمل دن';

  @override
  String get lightThemeDescription => 'ہمیشہ لائٹ تھیم استعمال کریں';

  @override
  String get darkThemeDescription => 'ہمیشہ ڈارک تھیم استعمال کریں';

  @override
  String get systemThemeDescription => 'ڈیوائس کی سیٹنگز کے مطابق';

  @override
  String get themeChangesApplyImmediately =>
      'تھیم کی تبدیلیاں فوری لاگو ہوتی ہیں';

  @override
  String get analytics => 'تجزیات';

  @override
  String get exportAnalyticsPDF => 'تجزیات پی ڈی ایف ایکسپورٹ کریں';

  @override
  String get refreshAnalytics => 'تجزیات ری فریش کریں';

  @override
  String get financialSummary => 'مالی خلاصہ';

  @override
  String get contactSummaries => 'رابطہ خلاصہ';

  @override
  String get expensesByCategory => 'زمرہ کے لحاظ سے اخراجات';

  @override
  String get incomeVsExpenseTrend => 'آمدنی بنام خرچہ رجحان';

  @override
  String get payablesVsReceivablesTrend => 'واجبات بنام وصولی رجحان';

  @override
  String get topContactsByBalance => 'بیلنس کے لحاظ سے ٹاپ رابطے';

  @override
  String get paymentStatusDistribution => 'ادائیگی کی صورتحال کی تقسیم';

  @override
  String get incomeByCategory => 'زمرہ کے لحاظ سے آمدنی';

  @override
  String get unlockAdvancedAnalytics =>
      'پریمیم کے ساتھ ایڈوانس تجزیات، رجحانات اور چارٹس ان لاک کریں۔';

  @override
  String get unlockPremium => 'پریمیم حاصل کریں';

  @override
  String get noContactActivity => 'اس مدت کے لیے کوئی رابطہ سرگرمی نہیں ہے';

  @override
  String get settled => 'تصفیہ ہو گیا';

  @override
  String get noExpensesPeriod => 'اس مدت کے لیے کوئی اخراجات نہیں ہیں';

  @override
  String get noDataTrends => 'رجحانات کے لیے کوئی ڈیٹا نہیں ہے';

  @override
  String get noPayableReceivableData => 'کوئی واجبات/وصولی کا ڈیٹا نہیں ہے';

  @override
  String get noContactData => 'رابطے کا کوئی ڈیٹا نہیں ہے';

  @override
  String get noPaymentStatusData => 'ادائیگی کی حیثیت کا کوئی ڈیٹا نہیں ہے';

  @override
  String get noIncome => 'اس مدت کے لیے کوئی آمدنی نہیں ہے';

  @override
  String get pdfReady => 'پی ڈی ایف تیار ہے';

  @override
  String get backupReady => 'بیک اپ تیار ہے';

  @override
  String get backupReadyMessage =>
      'آپ کا ڈیٹا بیس بیک اپ تیار ہے۔ کوئی عمل منتخب کریں:';

  @override
  String get analyticsPDFReadyMessage =>
      'آپ کی تجزیاتی پی ڈی ایف رپورٹ تیار ہے۔ کوئی عمل منتخب کریں:';

  @override
  String get saveCopy => 'کاپی محفوظ کریں';

  @override
  String get savedToDownloads => 'ڈاؤن لوڈز میں محفوظ ہو گیا';

  @override
  String get month => 'مہینہ';

  @override
  String get quarter => 'سه ماہی';

  @override
  String get year => 'سال';

  @override
  String get custom => 'حسب ضرورت';

  @override
  String get payableShort => 'قابل ادائیگی:';

  @override
  String get receivableShort => 'وصولی:';

  @override
  String get netBalance => 'خالص بیلنس';

  @override
  String get balanceReceivableMinusPayable => 'بیلنس (وصول − قابل ادائیگی)';

  @override
  String get netReceivable => 'خالص وصول';

  @override
  String get netPayable => 'خالص قابل ادائیگی';

  @override
  String get allTime => 'کل وقت:';

  @override
  String get expenses => 'اخراجات';

  @override
  String get noExpenses => 'اس مدت کے لیے کوئی اخراجات نہیں ہیں';

  @override
  String get expanded => 'پھیلا ہوا';

  @override
  String get collapsed => 'سُکڑا ہوا';

  @override
  String get notifications => 'اطلاعات';

  @override
  String get allNotificationsMarkedRead =>
      'تمام اطلاعات کو پڑھا ہوا نشان زد کر دیا گیا';

  @override
  String get markAllRead => 'سب پڑھا';

  @override
  String get clearAll => 'تمام صاف کریں';

  @override
  String get clearAllItemsConfirmation =>
      'کیا آپ واقعی تمام اشیاء کو صاف کرنا چاہتے ہیں؟';

  @override
  String get clearAllNotifications => 'تمام اطلاعات صاف کریں؟';

  @override
  String get clearAllNotificationsMessage =>
      'کیا آپ واقعی تمام اطلاعات کو حذف کرنا چاہتے ہیں؟ یہ عمل واپس نہیں کیا جا سکتا۔';

  @override
  String get unsyncedChanges => 'غیر مطابقت پذیر تبدیلیاں';

  @override
  String get pendingSync => 'سینک باقی';

  @override
  String get reminders => 'یاد دہانیاں';

  @override
  String get notificationsCleared => 'تمام اطلاعات صاف کر دی گئیں';

  @override
  String get noNotifications => 'کوئی اطلاع نہیں';

  @override
  String get noNotificationsDescription =>
      'آپ سب اپ ٹو ڈیٹ ہیں! ہم آپ کو مطلع کریں گے:\n\n• واجب الادا وصولیاں اور ادائیگیاں\n• لین دین کے اہم سنگ میل\n• بیک اپ ریمائنڈرز\n• اہم اپ ڈیٹس';

  @override
  String get notificationsTip =>
      'ٹپ: بروقت ریمائنڈرز حاصل کرنے کے لیے وصولیوں اور ادائیگیوں کے لیے واجب الادا تاریخیں مقرر کریں';

  @override
  String get justNow => 'ابھی';

  @override
  String get toggledDebugMode => 'ڈیبگ موڈ ٹوگل کر دیا گیا';

  @override
  String get debugToggleMode => 'ڈیبگ: موڈ ٹوگل کریں';

  @override
  String get premiumTitle => 'FlowKarobar پریمیم';

  @override
  String get unlockAllFeatures => 'تمام فیچرز ان لاک کریں';

  @override
  String get premiumMemberStatus => 'آپ پریمیم ممبر ہیں';

  @override
  String get premiumFeaturesActive => 'تمام پریمیم فیچرز فعال ہیں';

  @override
  String get featureCloudBackupTitle => 'خودکار کلاؤڈ بیک اپ';

  @override
  String get featureCloudBackupDesc =>
      'آپ کا ڈیٹا خودکار طور پر گوگل ڈرائیو پر بیک اپ ہو جاتا ہے۔ اپنے مالی ریکارڈز کبھی ضائع نہ کریں۔';

  @override
  String get featureAnalyticsTitle => 'ایڈوانس تجزیات';

  @override
  String get featureAnalyticsDesc =>
      'ایڈوانس چارٹس، رجحانات اور مالیاتی پیشن گوئی کے ساتھ تفصیلی بصیرت حاصل کریں۔';

  @override
  String get featurePdfReportsTitle => 'پی ڈی ایف رپورٹس';

  @override
  String get featurePdfReportsDesc =>
      'کسی بھی تاریخ کی حد کے لیے پی ڈی ایف رپورٹس، فروخت انوائسز اور خلاصے بنائیں۔';

  @override
  String get featureUnlimitedTitle => 'لامحدود آرڈرز اور ریکارڈز';

  @override
  String get featureUnlimitedDesc =>
      'خریداری، فروخت، لین دین، رابطوں، مصنوعات یا زمرہ جات پر کوئی حد نہیں۔';

  @override
  String get featureSupportTitle => 'ترجیحی سپورٹ';

  @override
  String get featureSupportDesc =>
      'کسی بھی مسئلے یا سوال کے لیے تیز تر جوابات اور سرشار سپورٹ حاصل کریں۔';

  @override
  String get featureEarlyAccessTitle => 'قبل از وقت رسائی';

  @override
  String get featureEarlyAccessDesc =>
      'سب کے لیے جاری ہونے سے پہلے نئے فیچرز آزمانے والے پہلے فرد بنیں۔';

  @override
  String get featureTemplatesTitle => 'حسب ضرورت میسج ٹیمپلیٹس';

  @override
  String get featureTemplatesDesc =>
      'کئی زبانوں میں یاد دہانیوں، رسیدوں اور شیئرنگ کے لیے واٹس ایپ میسج ٹیمپلیٹس کو حسب ضرورت بنائیں۔';

  @override
  String get featureMultiDeviceSyncTitle => 'ملٹی ڈیوائس سنک';

  @override
  String get featureMultiDeviceSyncDesc =>
      'گوگل ڈرائیو کا استعمال کرتے ہوئے اپنے تمام آلات پر اپنا ڈیٹا سنک کریں۔ آپ کے ریکارڈ ہمیشہ اپ ٹو ڈیٹ رہتے ہیں۔';

  @override
  String get featureMultipleCashbooksTitle => 'لامحدود کاروبار';

  @override
  String get featureMultipleCashbooksDesc =>
      'مختلف دکانوں، شاخوں یا ذاتی استعمال کے لیے جتنی ضرورت ہو اضافی کاروبار بنائیں اور ان کا انتظام کریں۔';

  @override
  String get featureUnlimitedSchedulesTitle => 'لامحدود شیڈولز';

  @override
  String get featureUnlimitedSchedulesDesc =>
      'اپنی باقاعدہ آمدنی اور اخراجات کے لیے لامحدود بار بار ہونے والے لین دین کے شیڈولز ترتیب دیں۔';

  @override
  String get featureUnlimitedVoiceExtractionTitle =>
      'لامحدود آواز اسمارٹ اخراج';

  @override
  String get featureUnlimitedVoiceExtractionDesc =>
      'مہینہ وار حد بندی کے بغیر آواز کمانڈز کے لیے اسمارٹ اخراج کا استعمال کریں۔ قدرتی زبان میں بول کر لین دین شامل کریں۔';

  @override
  String get featureUnlimitedReceiptExtractionTitle =>
      'لامحدود رسید اسمارٹ اخراج';

  @override
  String get featureUnlimitedReceiptExtractionDesc =>
      'مہینہ وار حد بندی کے بغیر رسید اسکیننگ کے لیے اسمارٹ اخراج کا استعمال کریں۔ رسیدوں سے رقم، تاجر اور زمرہ خودکار طور پر نکالیں۔';

  @override
  String get featureBulkImportTitle => 'بلک امپورٹ';

  @override
  String get featureBulkImportDesc =>
      'CSV فائلوں یا اپنے کلپ بورڈ (Google Sheets) سے سینکڑوں لین دین فوری طور پر امپورٹ کریں۔';

  @override
  String get featureBulkSettlementTitle => 'بلک سیٹلمنٹ (وصولی اور ادائیگی)';

  @override
  String get featureBulkSettlementDesc =>
      'ایک رابطے کی کھلی فروخت اور خریداری بیلنس ایک ساتھ سیٹل کریں۔ اختیاری طور پر دونوں طرف آف سیٹ کریں، پھر خالص رقم نقد لگائیں۔';

  @override
  String get premiumPlan => 'پریمیم پلان';

  @override
  String get lifetime => 'تاحیات';

  @override
  String get monthly => 'ماہانہ';

  @override
  String get yearly => 'سالانہ';

  @override
  String get bestValue => 'بہترین قیمت';

  @override
  String get chooseYourPlan => 'اپنا پلان منتخب کریں';

  @override
  String get cancelAnytime => 'کسی بھی وقت منسوخ کریں';

  @override
  String savePercentage(Object percentage) {
    return '$percentage% بچائیں';
  }

  @override
  String get oneTimePayment => 'ایک بار ادائیگی کریں، ہمیشہ کے لیے اپنائیں';

  @override
  String get recommended => 'تجویز کردہ';

  @override
  String get subscribeNow => 'ابھی سبسکرائب کریں';

  @override
  String get oneTimePaymentLifetime => 'ایک بار ادائیگی • تاحیات رسائی';

  @override
  String get processing => 'پروسیسنگ...';

  @override
  String get restorePurchases => 'خریداری بحال کریں';

  @override
  String get redeemLicense => 'لائسنس ریڈیم کریں';

  @override
  String get redeemLicenseTitle => 'پریمیم لائسنس ریڈیم کریں';

  @override
  String get redeemLicenseHint => 'موصولہ لائسنس کوڈ یا JSON چسپاں کریں';

  @override
  String get redeemLicenseSuccess => 'لائسنس سے پریمیم ان لاک ہو گیا';

  @override
  String get importLicenseFile => 'لائسنس فائل درآمد کریں';

  @override
  String get licenseInvalid => 'غلط یا خراب لائسنس';

  @override
  String get licenseExpired => 'یہ لائسنس ختم ہو چکا ہے';

  @override
  String get licenseWrongDevice => 'یہ لائسنس کسی اور ڈیوائس کے لیے ہے';

  @override
  String get generateTesterLicense => 'ٹیسٹر لائسنس بنائیں';

  @override
  String get testerLicenseCopied =>
      'ٹیسٹر لائسنس کاپی ہو گیا — فائل یا کوڈ شیئر کریں';

  @override
  String get premiumBenefitsNote =>
      'اپنے منتخب کردہ پلان کے ساتھ تمام پریمیم فیچرز ان لاک کریں۔ مستقل رسائی کے لیے لائف ٹائم منتخب کریں!';

  @override
  String get active => 'فعال';

  @override
  String get freeTrial => 'مفت ٹرائل';

  @override
  String get noPurchasesFound => 'بحال کرنے کے لیے کوئی خریداری نہیں ملی۔';

  @override
  String daysFreeTrial(int days) {
    return '$days دن کا مفت ٹرائل';
  }

  @override
  String monthFreeTrial(int months) {
    return '$months ماہ کا مفت ٹرائل';
  }

  @override
  String get googleDriveBackup => 'گوگل ڈرائیو بیک اپ';

  @override
  String get cloudBackupPremiumDesc =>
      'گوگل ڈرائیو پر کلاؤڈ بیک اپ پریمیم صارفین کے لیے دستیاب ہے۔';

  @override
  String get signOut => 'Sign Out';

  @override
  String get signInGoogleToBackup =>
      'اپنے ڈیٹا کا بیک اپ لینے کے لیے گوگل کے ساتھ سائن ان کریں';

  @override
  String get signInGoogle => 'گوگل کے ساتھ سائن ان کریں';

  @override
  String get googleServicesNote =>
      'نوٹ: بیک اپ کے لیے درست گوگل سروسز کنفیگریشن درکار ہے۔ اگر سائن ان ناکام ہو جائے تو اپنا سیٹ اپ چیک کریں۔';

  @override
  String get backupNow => 'ابھی بیک اپ لیں';

  @override
  String get noBackupsFound => 'کوئی بیک اپ نہیں ملا';

  @override
  String get availableBackups => 'دستیاب بیک اپ';

  @override
  String get restoreBackupTitle => 'بیک اپ بحال کریں؟';

  @override
  String get restoreBackupMessage =>
      'یہ آپ کے موجودہ ڈیٹا کو منتخب کردہ بیک اپ سے بدل دے گا۔ \n\n⚠️ بحالی کے بعد ایپ کو ری اسٹارٹ کرنے کی ضرورت ہوگی۔';

  @override
  String get restore => 'بحال کریں';

  @override
  String get restoreSuccessful => 'بحالی کامیاب';

  @override
  String get restoreSuccessfulMessage =>
      'ڈیٹا کامیابی سے بحال ہو گیا۔ تبدیلیاں لاگو کرنے کے لیے براہ کرم ایپ کو بند کر کے دوبارہ چلائیں۔';

  @override
  String get ok => 'ٹھیک ہے';

  @override
  String get categories => 'زمرہ جات';

  @override
  String get categoryHiddenSuccessfully => 'زمرہ کامیابی سے چھپا دیا گیا';

  @override
  String get categoryDeletedSuccessfully => 'زمرہ کامیابی سے حذف کر دیا گیا';

  @override
  String get defaultLabel => 'پہلے سے طے شدہ';

  @override
  String get addCategory => 'زمرہ شامل کریں';

  @override
  String get categoryName => 'زمرہ کا نام';

  @override
  String get suggestedIcons => 'تجویز کردہ آئیکنز';

  @override
  String get color => 'رنگ';

  @override
  String get allIcons => 'تمام آئیکنز';

  @override
  String get saveCategory => 'زمرہ محفوظ کریں';

  @override
  String get categoryAddedSuccessfully => 'زمرہ کامیابی سے شامل ہو گیا';

  @override
  String get editCategory => 'زمرہ میں ترمیم کریں';

  @override
  String get categoryUpdatedSuccessfully => 'زمرہ کامیابی سے اپ ڈیٹ ہو گیا';

  @override
  String get failedToUpdateCategory => 'زمرہ اپ ڈیٹ کرنے میں ناکامی';

  @override
  String get expenseCategory => 'اخراجات کا زمرہ';

  @override
  String get incomeCategory => 'آمدنی کا زمرہ';

  @override
  String get updateCategory => 'زمرہ اپ ڈیٹ کریں';

  @override
  String get searchContacts => 'رابطے تلاش کریں...';

  @override
  String get contacts => 'رابطے';

  @override
  String get noContactsYet => 'ابھی تک کوئی رابطہ نہیں ہے';

  @override
  String get noContactsFound => 'کوئی رابطہ نہیں ملا';

  @override
  String get addPeopleToTrack =>
      'اخراجات کو ٹریک کرنے کے لیے لوگوں کو شامل کریں';

  @override
  String get trySearchingDifferentName =>
      'کسی مختلف نام سے تلاش کرنے کی کوشش کریں';

  @override
  String get addContact => 'رابطہ شامل کریں';

  @override
  String get contactDeletedSuccessfully => 'رابطہ کامیابی سے حذف کر دیا گیا';

  @override
  String get contactPermissionDenied =>
      'رابطہ کی اجازت مسترد کر دی گئی۔ براہ کرم اسے ترتیبات میں فعال کریں۔';

  @override
  String errorPickingContact(String error) {
    return 'رابطہ منتخب کرنے میں خرابی: $error';
  }

  @override
  String get selectPhoneNumber => 'فون نمبر منتخب کریں';

  @override
  String get contactUpdatedSuccessfully => 'رابطہ کامیابی سے اپ ڈیٹ ہو گیا';

  @override
  String get contactAddedSuccessfully => 'رابطہ کامیابی سے شامل ہو گیا';

  @override
  String get editContact => 'رابطہ میں ترمیم کریں';

  @override
  String get importFromContacts => 'رابطوں سے درآمد کریں';

  @override
  String get phoneNumberOptional => 'فون نمبر (اختیاری)';

  @override
  String get emailOptional => 'ای میل (اختیاری)';

  @override
  String get addressNotesOptional => 'پتہ / نوٹس (اختیاری)';

  @override
  String get updateContact => 'رابطہ اپ ڈیٹ کریں';

  @override
  String get saveContact => 'رابطہ محفوظ کریں';

  @override
  String get myCashbooks => 'میرے کاروبار';

  @override
  String get manageCashbooks => 'متعدد کاروبار کا انتظام کریں';

  @override
  String get manageContacts => 'اپنے رابطوں کا انتظام کریں';

  @override
  String get manageCategories => 'مصنوعات کے زمرے، اسٹاک اور منافع منظم کریں';

  @override
  String get manageCurrencies => 'کرنسیوں کا انتظام کریں';

  @override
  String get googleDriveBackupRestore => 'گوگل ڈرائیو بیک اپ اور بحالی';

  @override
  String get messageTemplates => 'میسج ٹیمپلیٹس';

  @override
  String get customizeMessageTemplates =>
      'واٹس ایپ میسج ٹیمپلیٹس کو حسب ضرورت بنائیں';

  @override
  String get exportData => 'ڈیٹا ایکسپورٹ کریں';

  @override
  String get downloadDataCsvPdf =>
      'اپنا ڈیٹا CSV یا PDF کے طور پر ڈاؤن لوڈ کریں';

  @override
  String get premiumActive => 'پریمیم فعال ہے';

  @override
  String get about => 'ایپ کے بارے میں';

  @override
  String get rateUs => 'FlowKarobar کو ریٹ کریں';

  @override
  String get tagline => 'ہر پیسے کا حساب رکھیں';

  @override
  String versionInfo(String version, String buildNumber) {
    return 'ورژن $version (بلڈ $buildNumber)';
  }

  @override
  String get appDescription =>
      'FlowKarobar ایک جامع ذاتی مالیات اور کیش فلو مینیجر ہے۔ اپنے اخراجات، آمدنی، وصولی اور واجب الادا رقوم کو ایک ہی جگہ پر ٹریک کریں۔ خصوصیات میں رسید اسکیننگ، واٹس ایپ انٹیگریشن، کلاؤڈ بیک اپ، اور خوبصورت تجزیات شامل ہیں۔';

  @override
  String get openSourceLicenses => 'اوپن سورس لائسنس';

  @override
  String get developedBy => 'تیار کردہ از';

  @override
  String get developerName => 'TamataSoft';

  @override
  String get userGuide => 'یوزر گائیڈ';

  @override
  String get guideGettingStarted => 'شروع کرنا';

  @override
  String get guideGettingStartedDesc =>
      'لین دین شامل کرنا اور اپنے کاروبار کا انتظام کرنا سیکھیں۔';

  @override
  String get guideManagingMoney => 'پیسوں کا انتظام';

  @override
  String get guideManagingMoneyDesc =>
      'اپنی آمدنی، اخراجات، وصولی اور واجب الادا رقوم کو ٹریک کریں۔';

  @override
  String get guideRelationships => 'تعلقات اور منسلک لین دین';

  @override
  String get guideRelationshipsDesc =>
      'رابطوں کے ساتھ لین دین کو جوڑنے اور قرضوں کو ٹریک کرنے کا طریقہ سمجھیں۔';

  @override
  String get guideSharing => 'ڈیپ لنکس اور سنک';

  @override
  String get guideSharingDesc =>
      'کاپی کیے گئے لنکس سے ریکارڈ کھولیں اور آلات کے درمیان ڈیٹا سنک کریں۔';

  @override
  String get guideAdvancedFeatures => 'ایڈوانس فیچرز';

  @override
  String get guideAdvancedFeaturesDesc =>
      'رسید اسکیننگ اور کلاؤڈ بیک اپ کا استعمال کریں۔';

  @override
  String get guideCustomization => 'حسب ضرورت بنانا';

  @override
  String get guideCustomizationDesc =>
      'زمرہ جات، کرنسیاں، تھیمز اور زبانوں کو اپنی مرضی کے مطابق بنائیں۔';

  @override
  String get guideAddTransaction => 'لین دین کیسے شامل کریں؟';

  @override
  String get guideAddTransactionStep =>
      'ڈیش بورڈ یا ٹرانزیکشن اسکرین پر \'+\' بٹن پر ٹیپ کریں، رقم درج کریں، زمرہ منتخب کریں، اور محفوظ کریں۔';

  @override
  String get guideSwitchCashbook => 'کاروبار کیسے تبدیل کریں؟';

  @override
  String get guideSwitchCashbookStep =>
      'کاروبار مینیجر کھولنے کے لیے ڈیش بورڈ ہیڈر پر کاروبار کے نام پر ٹیپ کریں اور دوسرا منتخب کریں۔';

  @override
  String get guideTrackReceivables => 'وصولیوں کو ٹریک کرنا';

  @override
  String get guideTrackReceivablesStep =>
      'لوگوں کے ذمے آپ کی رقم کو ٹریک کرنے کے لیے \'وصولی\' سیکشن استعمال کریں۔ خودکار طور پر آمدنی بنانے کے لیے آپ انہیں وصول شدہ کے طور پر نشان زد کر سکتے ہیں۔';

  @override
  String get guideTrackPayablesStep =>
      'دوسروں کو آپ کے ذمے رقم کو ٹریک کرنے کے لیے \'واجبات\' سیکشن استعمال کریں۔ خودکار طور پر اخراجات بنانے کے لیے آپ انہیں ادا شدہ کے طور پر نشان زد کر سکتے ہیں۔';

  @override
  String get guideLinkedTransactions =>
      'منسلک لین دین (Linked Transactions) کیا ہیں؟';

  @override
  String get guideLinkedTransactionsStep =>
      'منسلک لین دین ایک خرچے کو وصولی سے یا آمدنی کو واجب الادا رقم سے جوڑتے ہیں۔\n\nمثال: آپ نے دوست کے لنچ کے لیے 50 روپے ادا کیے۔ آپ 50 روپے کا خرچہ (Expense) ریکارڈ کرتے ہیں اور اسے اس دوست کے لیے \'Paid FOR\' کے طور پر لنک کرتے ہیں۔ یہ خودکار طور پر اس دوست کے لیے 50 روپے کی وصولی (Receivable) بنا دیتا ہے۔';

  @override
  String get guideSplitBill => 'بل کی تقسیم (Split Bill) کیسے استعمال کریں؟';

  @override
  String get guideSplitBillStep =>
      'خرچہ شامل کرتے وقت \'Split Bill\' پر ٹیپ کریں۔ آپ کل رقم کو متعدد رابطوں کے درمیان برابر یا فیصد کے حساب سے تقسیم کر سکتے ہیں۔ ایپ ہر شخص کے حصے کے لیے الگ الگ وصولیاں (Receivables) بنا دے گی۔';

  @override
  String get guideDeepLinks => 'ڈیپ لنکس کے ذریعے شیئرنگ';

  @override
  String get guideDeepLinksStep =>
      'کسی بھی لین دین یا وصولی پر \'Share\' آئیکن پر ٹیپ کریں۔ یہ ایک منفرد لنک تیار کرتا ہے۔ جب وصول کنندہ اپنے آلے پر لنک پر کلک کرے گا، تو FlowKarobar کھل جائے گا اور انہیں اس لین دین کو اپنے کاروبار میں درآمد (Import) کرنے کی اجازت دے گا۔';

  @override
  String get guideImportDeepLink => 'شیئر کردہ لین دین کو کیسے درآمد کریں؟';

  @override
  String get guideImportDeepLinkStep =>
      'جب آپ کو واٹس ایپ یا میسج کے ذریعے FlowKarobar لنک ملے، تو بس اس پر ٹیپ کریں۔ ایپ تفصیلات دکھاتے ہوئے ایک پریویو اسکرین کھولے گی۔ اسے اپنے ریکارڈ میں شامل کرنے کے لیے \'Import\' پر ٹیپ کریں۔ اگر یہ تصفیہ (Settlement) ہے، تو یہ آپ کے موجودہ زیر التواء ریکارڈ کو اپ ڈیٹ کر دے گا۔';

  @override
  String get guideSyncDevices => 'کاروبار کو دوسرے آلے پر کیسے شیئر کریں؟';

  @override
  String get guideSyncDevicesStep =>
      '1. اپنے پہلے آلے پر سیٹنگز میں \'Google Drive Backup\' فعال کریں۔\n2. دوسرے آلے پر، اسی گوگل اکاؤنٹ سے سائن ان کریں۔\n3. بیک اپ سیٹنگز میں جائیں اور اپنا کاروبار ڈیٹا ڈاؤن لوڈ کرنے کے لیے \'Restore\' پر ٹیپ کریں۔ مسلسل ریئل ٹائم اپ ڈیٹس کے لیے \'Sync Now\' استعمال کریں۔';

  @override
  String get guideCloudBackup => 'کلاؤڈ بیک اپ اور سنک';

  @override
  String get guideCloudBackupStep =>
      'اپنے ڈیٹا کو محفوظ رکھنے اور متعدد آلات پر سنک کرنے کے لیے سیٹنگز میں گوگل ڈرائیو بیک اپ فعال کریں۔';

  @override
  String get guideScanReceipt => 'رسید اسکیننگ';

  @override
  String get guideScanReceiptStep =>
      'اپنی کاغذی رسیدوں سے رقم اور تاجر کی معلومات خودکار طور پر نکالنے کے لیے ڈیش بورڈ پر \'اسکین\' ایکشن استعمال کریں۔';

  @override
  String get copyright => '© 2026 TamataSoft. جملہ حقوق محفوظ ہیں۔';

  @override
  String get receiptScan => 'رسید اسکین';

  @override
  String get cloudBackup => 'کلاؤڈ بیک اپ';

  @override
  String get multilingual => 'کثیر لسانی';

  @override
  String get privacyHighlight => 'نجی اور محفوظ';

  @override
  String get privacyHighlightDesc =>
      'آپ کا مالیاتی ڈیٹا آپ کے آلے یا آپ کے نجی کلاؤڈ میں رہتا ہے۔ کوئی اور اس تک رسائی حاصل نہیں کر سکتا۔';

  @override
  String get privacyPolicy => 'رازداری کی پالیسی';

  @override
  String get privacyPolicyDesc =>
      'ہم آپ کی رازداری کی قدر کرتے ہیں۔ آپ کا ڈیٹا مقامی طور پر آپ کے آلے پر محفوظ کیا جاتا ہے اور اسے اختیاری طور پر آپ کے نجی گوگل ڈرائیو کے ساتھ سنک کیا جا سکتا ہے۔ ہمیں آپ کے مالی ریکارڈ تک رسائی حاصل نہیں ہے۔';

  @override
  String get availableCash => 'دستیاب رقم';

  @override
  String get quickActions => 'فوری کارروائیاں';

  @override
  String get add => 'شامل کریں';

  @override
  String get bulkImportLoadingContent => 'ڈیٹا لوڈ ہو رہا ہے…';

  @override
  String bulkImportProgress(int percent, int current, int total) {
    return '$percent% ($current / $total)';
  }

  @override
  String bulkImportPreviewLimited(int shown, int total) {
    return 'پیش نظارہ میں پہلی $shown قطاریں، کل $total';
  }

  @override
  String bulkImportPreviewShowingFirst(int shown, int total) {
    return 'کل $total میں سے پہلی $shown قطاروں کا پیش نظارہ';
  }

  @override
  String get bulkImportPreviewShowAll => 'سب دکھائیں';

  @override
  String get bulkImportPreviewShowLess => 'کم دکھائیں';

  @override
  String bulkImportPreviewShowingAllRows(int total) {
    return 'تمام $total قطاریں دکھائی جا رہی ہیں';
  }

  @override
  String get bulkImportLinkColumn => 'قابل وصول / قابل ادائیگی';

  @override
  String get bulkImportDefaultLink => 'طے شدہ قابل وصول / قابل ادائیگی';

  @override
  String get bulkImportUpdatingPreview => 'پیش نظارہ اپ ڈیٹ ہو رہا ہے…';

  @override
  String get scanReceipt => 'رسید اسکین کریں';

  @override
  String get voiceAdd => 'آواز سے شامل کریں';

  @override
  String get scan => 'اسکین';

  @override
  String get recentTransactions => 'حالیہ لین دین';

  @override
  String get recentUpdates => 'حالیہ اپڈیٹس';

  @override
  String get viewAll => 'تمام دیکھیں';

  @override
  String get noTransactionsYet => 'ابھی تک کوئی لین دین نہیں ہے';

  @override
  String get tapToAddFirst =>
      'اپنا پہلا لین دین شامل کرنے کے لیے + پر ٹیپ کریں';

  @override
  String get cashFlow => 'کیش فلو';

  @override
  String get netCash => 'خالص رقم';

  @override
  String get lendingCredit => 'ادھار اور کریڈٹ';

  @override
  String get netCredit => 'خالص کریڈٹ';

  @override
  String get profitAndLoss => 'نفع اور نقصان';

  @override
  String get receive => 'وصول کریں';

  @override
  String get appTour => 'ایپ ٹور';

  @override
  String get resetOnboardingSubtitle =>
      'اسے دوبارہ دیکھنے کے لیے ایپ ٹور کو ری سیٹ کریں';

  @override
  String get resetOnboardingConfirmation =>
      'کیا آپ واقعی ایپ ٹور کو ری سیٹ کرنا چاہتے ہیں؟ اگلی بار شروع کرنے پر آپ کو آن بورڈنگ اسکرینز دوبارہ نظر آئیں گی۔';

  @override
  String get onboardingResetSuccess => 'ایپ ٹور کامیابی سے ری سیٹ ہو گیا';

  @override
  String get tourWelcome => 'FlowKarobar میں خوش آمدید!';

  @override
  String get tourWelcomeDesc =>
      'شروع کرنے میں آپ کی مدد کے لیے ایک مختصر ٹور لیں';

  @override
  String get tourDashboardHeaderTitle => 'کاروبار منتخب کنندہ';

  @override
  String get tourDashboardHeaderDesc =>
      'اپنے کاروبار کے درمیان سوئچ کرنے یا نیا بنانے کے لیے یہاں ٹیپ کریں';

  @override
  String get tourBalanceTitle => 'دستیاب رقم';

  @override
  String get tourBalanceDesc =>
      'آپ کی کل دستیاب نقد بیلنس یہاں دکھائی جاتی ہے۔ لین دین شامل کرنے پر یہ خودکار طور پر اپ ڈیٹ ہوتی ہے';

  @override
  String get tourCashFlowTitle => 'نقدی بہاؤ';

  @override
  String get tourCashFlowDesc =>
      'اپنی آمدنی، اخراجات اور خالص نقدی بہاؤ دیکھیں۔ لین دین فلٹر کرنے کے لیے کسی بھی کارڈ پر ٹیپ کریں';

  @override
  String get tourLendingTitle => 'قرض اور کریڈٹ';

  @override
  String get tourLendingDesc =>
      'لوگوں کے ذمے آپ کی رقم (وصولی) اور آپ کے ذمے رقم (واجب الادا) کو ٹریک کریں۔ تفصیلات دیکھنے کے لیے ٹیپ کریں';

  @override
  String get tourQuickActionsTitle => 'فوری کارروائیاں';

  @override
  String get tourQuickActionsDesc =>
      'مرکزی بٹن سے فروخت، خریداری یا ادائیگی بنائیں۔ کوئی اور فوری کارروائی چننے کے لیے دیر تک دبائیں';

  @override
  String get tourRecentTransactionsTitle => 'حالیہ لین دین';

  @override
  String get tourRecentTransactionsDesc =>
      'اپنے حالیہ لین دین یہاں دیکھیں۔ مکمل تفصیلات دیکھنے کے لیے کسی بھی لین دین پر ٹیپ کریں';

  @override
  String get tourBottomNavTitle => 'نیویگیشن';

  @override
  String get tourBottomNavDesc =>
      'نیچے نیویگیشن کا استعمال کرتے ہوئے ڈیش بورڈ، لین دین، تجزیات اور سیٹنگز کے درمیان سوئچ کریں';

  @override
  String get tourNext => 'اگلا';

  @override
  String get tourSkip => 'چھوڑیں';

  @override
  String get tourStartTour => 'ٹور شروع کریں';

  @override
  String get tourCompleted => 'ٹور مکمل';

  @override
  String get tourGotIt => 'سمجھ گئے!';

  @override
  String get tourTransactionsSearchTitle => 'لین دین تلاش کریں';

  @override
  String get tourTransactionsSearchDesc =>
      'تفصیل یا رقم کے ذریعے کسی بھی لین دین کو جلدی سے تلاش کریں۔';

  @override
  String get tourTransactionsFilterTitle => 'اعلی درجے کے فلٹرز';

  @override
  String get tourTransactionsFilterDesc =>
      'مخصوص معلومات حاصل کرنے کے لیے تاریخ، زمرہ یا رابطے کے لحاظ سے فلٹر کریں۔';

  @override
  String get tourTransactionsListTitle => 'لین دین کی تاریخ';

  @override
  String get tourTransactionsListDesc =>
      'آپ کے لین دین تاریخ کے لحاظ سے گروپ کیے گئے ہیں۔ کسی بھی آئٹم کو ایڈٹ یا ڈیلیٹ کرنے کے لیے بائیں یا دائیں سوائپ کریں۔';

  @override
  String get tourTransactionsFabTitle => 'نیا شامل کریں';

  @override
  String get tourTransactionsFabDesc =>
      'نئی آمدنی یا اخراجات کا اندراج کرنے کے لیے یہاں ٹیپ کریں۔';

  @override
  String get tourAnalyticsDateRangeTitle => 'تاریخ کی حد کا انتخاب';

  @override
  String get tourAnalyticsDateRangeDesc =>
      'اپنے ڈیٹا کا تجزیہ کرنے کے لیے ماہانہ، سہ ماہی، سالانہ یا حسب ضرورت تاریخ کی حدود کے درمیان سوئچ کریں۔';

  @override
  String get tourAnalyticsExportPdfTitle => 'پی ڈی ایف رپورٹ ایکسپورٹ کریں';

  @override
  String get tourAnalyticsExportPdfDesc =>
      'اپنے مالیاتی تجزیات کی پیشہ ورانہ پی ڈی ایف رپورٹس تیار کریں اور شیئر کریں۔';

  @override
  String get tourAnalyticsFinancialSummaryTitle => 'مالی خلاصہ';

  @override
  String get tourAnalyticsFinancialSummaryDesc =>
      'منتخب کردہ مدت کے لیے اپنے کل واجبات، وصولی، آمدنی اور اخراجات کا فوری جائزہ حاصل کریں۔';

  @override
  String get tourAnalyticsChartsTitle => 'بصری بصیرت';

  @override
  String get tourAnalyticsChartsDesc =>
      'انٹرایکٹو چارٹس اور زمرہ جات کی تفصیل کے ذریعے اپنی خرچ کرنے کی عادات اور رجحانات کو سمجھیں۔';

  @override
  String get tourSettingsProfileTitle => 'صارف کا پروفائل';

  @override
  String get tourSettingsProfileDesc =>
      'اپنی ذاتی معلومات، پروفائل تصویر، اور اکاؤنٹ کی تفصیلات کا انتظام کریں۔';

  @override
  String get tourSettingsAppPreferencesTitle => 'ایپ کی ترجیحات';

  @override
  String get tourSettingsAppPreferencesDesc =>
      'زبان، فونٹ، اور تھیم (ڈارک/لائٹ موڈ) تبدیل کر کے ایپ کے تجربے کو اپنی مرضی کے مطابق بنائیں۔';

  @override
  String get tourSettingsBackupTitle => 'ڈیٹا کی حفاظت';

  @override
  String get tourSettingsBackupDesc =>
      'گوگل ڈرائیو بیک اپ اور ریسٹور سیٹ اپ کر کے اپنے ڈیٹا کو محفوظ رکھیں۔';

  @override
  String get tourSettingsPremiumTitle => 'پریمیم خصوصیات';

  @override
  String get tourSettingsPremiumDesc =>
      'فلو کاروبار پریمیم کے ساتھ فروخت، فروخت والے مصنوعات، کیٹلاگ، پروڈکشن، تجزیات اور بہت کچھ ان لاک کریں۔';

  @override
  String get tourAddTxAmountTitle => 'رقم درج کریں';

  @override
  String get tourAddTxAmountDesc =>
      'یہاں لین دین کی رقم ٹائپ کریں۔ اگر ضرورت ہو تو کیلکولیٹر استعمال کریں۔';

  @override
  String get tourAddTxCategoryTitle => 'زمرہ منتخب کریں';

  @override
  String get tourAddTxCategoryDesc =>
      'تجزیات میں بہتر معلومات حاصل کرنے کے لیے اپنے لین دین کی درجہ بندی کریں۔';

  @override
  String get tourAddTxContactTitle => 'رابطہ لنک کریں';

  @override
  String get tourAddTxContactDesc =>
      'اختیاری: واجبات یا وصولی کو ٹریک کرنے کے لیے اس لین دین کو کسی رابطے سے لنک کریں۔';

  @override
  String get tourAddTxDateTitle => 'لین دین کی تاریخ';

  @override
  String get tourAddTxDateDesc =>
      'آپ آج یا کسی بھی ماضی/مستقبل کی تاریخ کے لیے لین دین ریکارڈ کر سکتے ہیں۔';

  @override
  String get tourAddTxSaveTitle => 'لین دین محفوظ کریں';

  @override
  String get tourAddTxSaveDesc =>
      'اپنا لین دین محفوظ کرنے کے لیے یہاں ٹیپ کریں۔ آپ اسے فوری طور پر واٹس ایپ کے ذریعے شیئر بھی کر سکتے ہیں۔';

  @override
  String get tourBackupAuthTitle => 'گوگل سائن ان';

  @override
  String get tourBackupAuthDesc =>
      'کلاؤڈ بیک اپ کو فعال کرنے اور آلات کے درمیان مطابقت پذیری کے لیے اپنے گوگل اکاؤنٹ سے سائن ان کریں۔';

  @override
  String get tourBackupSyncTitle => 'مطابقت پذیری';

  @override
  String get tourBackupSyncDesc =>
      'اپنے ڈیٹا کو خودکار طور پر ہم آہنگ رکھیں۔ آپ یہاں اپنے مقامی اور کلاؤڈ ورژن دیکھ سکتے ہیں۔';

  @override
  String get tourBackupNowTitle => 'دستی بیک اپ';

  @override
  String get tourBackupNowDesc =>
      'کسی بھی وقت گوگل ڈرائیو پر اپنے ڈیٹا کا مکمل بیک اپ بنائیں۔';

  @override
  String get tourReceivablesListTitle => 'وصولی کی فہرست';

  @override
  String get tourReceivablesListDesc =>
      'لوگوں کے ذمے آپ کی تمام رقم دیکھیں۔ انتظام کرنے کے لیے ٹیپ کریں۔';

  @override
  String get tourPayablesListTitle => 'واجبات کی فہرست';

  @override
  String get tourPayablesListDesc =>
      'آپ کے ذمے تمام رقم دیکھیں۔ انتظام کرنے کے لیے ٹیپ کریں۔';

  @override
  String get tourShowMeHow => 'آئیے کوشش کریں';

  @override
  String get messageTemplatesDesc =>
      'میسج ٹیمپلیٹس کو حسب ضرورت بنانا پریمیم صارفین کے لیے دستیاب ہے۔';

  @override
  String get upgradeToPremium => 'پریمیم میں اپ گریڈ کریں';

  @override
  String get receivableReminders => 'وصولی کی یاد دہانیاں';

  @override
  String get pendingReceivable => 'زیر التواء وصولی';

  @override
  String get receivedPayment => 'وصول شدہ ادائیگی';

  @override
  String get payableReminders => 'واجب الادا یاد دہانیاں';

  @override
  String get pendingPayable => 'زیر التواء واجبات';

  @override
  String get paidPayable => 'ادا شدہ واجبات';

  @override
  String get transactionMessages => 'لین دین کے پیغامات';

  @override
  String get transactionReceipt => 'لین دین کی رسید';

  @override
  String get transactionSharePaidFor => 'لین دین شیئر - ادا کیا گیا';

  @override
  String get transactionSharePaidBy => 'لین دین شیئر - ادا کیا گیا بذریعہ';

  @override
  String get transactionShareWillReceive => 'لین دین شیئر - موصول ہوگا';

  @override
  String get transactionShareReceivedFrom => 'لین دین شیئر - موصول ہوا از';

  @override
  String get transactionShareGeneric => 'لین دین شیئر - عمومی';

  @override
  String get shareMessages => 'شیئر پیغامات';

  @override
  String get receivableSharePending => 'وصولی شیئر - زیر التواء';

  @override
  String get receivableShareReceived => 'وصولی شیئر - وصول شدہ';

  @override
  String get payableSharePending => 'واجبات شیئر - زیر التواء';

  @override
  String get payableSharePaid => 'واجبات شیئر - ادا شدہ';

  @override
  String get resetToDefault => 'ڈیفالٹ پر ری سیٹ کریں';

  @override
  String get resetTemplateTitle => 'ٹیمپلیٹ ری سیٹ کریں';

  @override
  String get resetTemplateMessage =>
      'کیا آپ واقعی اس ٹیمپلیٹ کو ڈیفالٹ پر ری سیٹ کرنا چاہتے ہیں؟ اس عمل کو واپس نہیں لیا جا سکتا۔';

  @override
  String get templateSaved => 'ٹیمپلیٹ کامیابی سے محفوظ ہو گیا';

  @override
  String get templateReset => 'ٹیمپلیٹ ڈیفالٹ پر ری سیٹ ہو گیا';

  @override
  String get enterTemplateText => 'ٹیمپلیٹ ٹیکسٹ درج کریں...';

  @override
  String useVariableHint(Object variableName) {
    return 'حرکی مواد کے لیے $variableName استعمال کریں';
  }

  @override
  String get saveTemplate => 'ٹیمپلیٹ محفوظ کریں';

  @override
  String get availableVariables => 'دستیاب متغیرات';

  @override
  String get variablesInstructions =>
      'آپ اپنے ٹیمپلیٹس میں یہ متغیرات استعمال کر سکتے ہیں:';

  @override
  String variableContactName(Object contactName) {
    return '• $contactName - رابطے کا نام';
  }

  @override
  String variableAmount(Object amount) {
    return '• $amount - کرنسی کے ساتھ فارمیٹ شدہ رقم';
  }

  @override
  String variableDescription(Object description) {
    return '• $description - لین دین/وصولی/واجبات کی تفصیل';
  }

  @override
  String variableDate(Object date) {
    return '• $date - فارمیٹ شدہ تاریخ';
  }

  @override
  String variableDueDate(Object dueDate) {
    return '• $dueDate - فارمیٹ شدہ واجب الادا تاریخ';
  }

  @override
  String variableCategoryName(Object categoryName) {
    return '• $categoryName - زمرہ کا نام';
  }

  @override
  String variableLink(Object link) {
    return '• $link - ڈیپ لنک یو آر ایل';
  }

  @override
  String variableType(Object type) {
    return '• $type - لین دین کی قسم (آمدنی/خرچہ)';
  }

  @override
  String variableStatus(Object status) {
    return '• $status - اسٹیٹس ٹیکسٹ';
  }

  @override
  String variableRelationship(Object relationship) {
    return '• $relationship - تعلق کا ٹیکسٹ';
  }

  @override
  String get noCurrencies => 'کوئی کرنسی نہیں ہے';

  @override
  String get currencyDeleted => 'کرنسی کامیابی سے حذف کر دی گئی';

  @override
  String get addCurrency => 'کرنسی شامل کریں';

  @override
  String get currencyNameLabel => 'کرنسی کا نام';

  @override
  String get currencyNameHint => 'مثلاً یورو، برطانوی پاؤنڈ';

  @override
  String get pleaseEnterCurrencyName => 'براہ کرم کرنسی کا نام درج کریں';

  @override
  String get currencySymbolLabel => 'کرنسی کی علامت';

  @override
  String get currencySymbolHint => 'مثلاً €، £، ¥';

  @override
  String get currencySymbolHelper =>
      'آپ ایموجی، حروف یا علامات استعمال کر سکتے ہیں';

  @override
  String get pleaseEnterCurrencySymbol => 'براہ کرم کرنسی کی علامت درج کریں';

  @override
  String get symbolLengthError => 'علامت 10 حروف یا اس سے کم ہونی چاہیے';

  @override
  String get currencyCodeLabel => 'کرنسی کوڈ';

  @override
  String get currencyCodeHint => 'مثلاً EUR, GBP, JPY';

  @override
  String get currencyCodeHelper => 'ISO 4217 کوڈ (3 حروف)';

  @override
  String get pleaseEnterCurrencyCode => 'براہ کرم کرنسی کوڈ درج کریں';

  @override
  String get codeLengthError => 'کوڈ بالکل 3 حروف کا ہونا چاہیے';

  @override
  String get decimalPlacesLabel => 'اعشاریہ کے مقامات';

  @override
  String get decimalPlacesHelper => 'اعشاریہ کے بعد ہندسوں کی تعداد';

  @override
  String get scaleFactorLabel => 'ڈسپلے یونٹ / اسکیل فیکٹر';

  @override
  String get scaleFactorHelper =>
      'صاف ڈسپلے کے لیے رقم کو اس قیمت سے تقسیم کریں';

  @override
  String get scaleWhole => 'مکمل اکائیاں (1)';

  @override
  String get scaleThousands => 'ہزار (1K)';

  @override
  String get scaleLakhs => 'لاکھ (1L)';

  @override
  String get scaleMillions => 'ملین (1M)';

  @override
  String get scaleCrores => 'کروڑ (1Cr)';

  @override
  String get scaleBillions => 'بلین (1B)';

  @override
  String get noDecimals => '0 (کوئی اعشاریہ نہیں)';

  @override
  String get oneDecimal => '1 اعشاریہ کا مقام';

  @override
  String get twoDecimals => '2 اعشاریہ کے مقامات';

  @override
  String get saveCurrency => 'کرنسی محفوظ کریں';

  @override
  String get currencyAdded => 'کرنسی کامیابی سے شامل کر دی گئی';

  @override
  String get editCurrency => 'کرنسی میں ترمیم کریں';

  @override
  String get updateCurrency => 'کرنسی اپ ڈیٹ کریں';

  @override
  String get currencyUpdated => 'کرنسی کامیابی سے اپ ڈیٹ کر دی گئی';

  @override
  String get selectDateRange => 'تاریخ کی حد منتخب کریں';

  @override
  String get exportSuccessful => 'ایکسپورٹ کامیاب';

  @override
  String get openFile => 'فائل کھولیں';

  @override
  String get transactionHistoryReady =>
      'آپ کی لین دین کی ہسٹری شیئر کرنے کے لیے تیار ہے۔';

  @override
  String get done => 'ہو گیا';

  @override
  String get pdfReportReady =>
      'آپ کی پی ڈی ایف رپورٹ تیار ہے۔ کوئی عمل منتخب کریں:';

  @override
  String get testPdfReady => 'ٹیسٹ پی ڈی ایف تیار ہے';

  @override
  String get testPdfCategoriesReady =>
      'تمام زمروں کے ساتھ ٹیسٹ پی ڈی ایف تیار ہے۔ کوئی عمل منتخب کریں:';

  @override
  String get exportYourData => 'اپنا ڈیٹا ایکسپورٹ کریں';

  @override
  String get downloadHistoryCsvPdf =>
      'اپنی لین دین کی ہسٹری CSV یا PDF کے طور پر ڈاؤن لوڈ کریں';

  @override
  String get simpleExtractionResults => 'سادہ اخراج کے نتائج';

  @override
  String smartExtractionQuotaLeft(Object remaining, Object total) {
    return 'اس مہینے $remaining / $total باقی';
  }

  @override
  String get smartExtractionUnlimited => 'لامحدود';

  @override
  String get useSmartExtractionForBetterResults =>
      'بہتر نتائج کے لیے سمارٹ اخراج استعمال کریں۔';

  @override
  String get getIt => 'حاصل کریں';

  @override
  String get amountCalculatorTitle => 'رقم کا حساب لگائیں';

  @override
  String get amountCalculatorUndo => 'کالعدم کریں';

  @override
  String get amountCalculatorMultiply => 'ضرب';

  @override
  String get amountCalculatorDivide => 'تقسیم';

  @override
  String get amountCalculatorPercent => 'فیصد (%)';

  @override
  String get amountCalculatorButtonTooltip => 'کیلکولیٹر کھولیں';

  @override
  String get amountCalculatorOriginal => 'اصل';

  @override
  String get amountCalculatorResult => 'Result';

  @override
  String get startDate => 'شروع کی تاریخ';

  @override
  String get endDate => 'ختم ہونے کی تاریخ';

  @override
  String get selectDate => 'تاریخ منتخب کریں';

  @override
  String get exportSummary => 'ایکسپورٹ خلاصہ';

  @override
  String get totalTransactions => 'کل لین دین';

  @override
  String get includePayablesReceivables =>
      'واجب الادا اور وصول طلب رقم شامل کریں';

  @override
  String get includePayablesReceivablesSubtitle =>
      'رپورٹ میں بقایا جات اور فہرستیں شامل کریں';

  @override
  String get exportAsCSV => 'CSV کے طور پر ایکسپورٹ کریں';

  @override
  String get exportAsCSVSubtitle => 'مفت • ایکسل یا گوگل شیٹس میں کھولیں';

  @override
  String get exportAsPDF => 'PDF کے طور پر ایکسپورٹ کریں';

  @override
  String get exportAsPDFSubtitle => 'پریمیم • خلاصہ کے ساتھ خوبصورت رپورٹ';

  @override
  String get csvInfoNote =>
      'سی ایس وی فائلیں ایکسل یا گوگل شیٹس میں کھولی جا سکتی ہیں۔ پی ڈی ایف رپورٹ شیئرنگ کے لیے بہترین ہیں۔';

  @override
  String get testCategoriesPdf => 'ٹیسٹ زمرہ جات پی ڈی ایف (آئیکنز)';

  @override
  String get duplicate => 'ڈپلیکیٹ';

  @override
  String get transactionDetails => 'لین دین کی تفصیلات';

  @override
  String get autoGenerated => 'خودکار طریقے سے تیار کردہ';

  @override
  String get scheduled => 'شیڈول شدہ';

  @override
  String get sendMessage => 'پیغام بھیجیں';

  @override
  String get linkedEntry => 'منسلک اندراج';

  @override
  String paidOn(String date) {
    return 'ادائیگی کی تاریخ: $date';
  }

  @override
  String get deleteTransactionTitle => 'لین دین حذف کریں';

  @override
  String get deleteTransactionMessage =>
      'کیا آپ واقعی اس لین دین کو حذف کرنا چاہتے ہیں؟ یہ عمل واپس نہیں لیا جا سکتا۔';

  @override
  String get transactionDeleted => 'لین دین حذف کر دیا گیا';

  @override
  String get errorLoadingCurrency => 'کرنسی لوڈ کرنے میں غلطی';

  @override
  String get balanceLabel => 'بیلنس';

  @override
  String get periodNet => 'مدت کا خالص';

  @override
  String get errorLabel => 'غلطی';

  @override
  String get importTransaction => 'لین دین درآمد کریں';

  @override
  String get importReceivable => 'وصولی درآمد کریں';

  @override
  String get importPayable => 'واجبات درآمد کریں';

  @override
  String sharedBy(String name) {
    return '$name کی طرف سے شیئر کیا گیا';
  }

  @override
  String get sender => 'بھیجنے والا';

  @override
  String get someone => 'کوئی';

  @override
  String markedAsStatus(String name, String status) {
    return '$name نے اسے $status کے طور پر نشان زد کیا ہے۔ اپنا مقامی ریکارڈ اپ ڈیٹ کریں؟';
  }

  @override
  String get itemAlreadyImported => 'یہ چیز پہلے ہی درآمد کی جا چکی ہے۔';

  @override
  String get importDetails => 'تفصیلات درآمد کریں';

  @override
  String get viewDetails => 'تفصیلات دیکھیں';

  @override
  String get importClassificationReceivableQuestion =>
      'آپ اس وصولی کو کیسے ریکارڈ کرنا چاہیں گے؟';

  @override
  String importClassificationReceivableOptionPaidFor(String contact) {
    return 'میں نے یہ خرچ اٹھایا — $contact مجھے واپس دے گا۔';
  }

  @override
  String get importClassificationReceivableOptionWillReceive =>
      'یہ میری خدمات، تحفہ یا دوسری آمدنی کے لیے ہے۔';

  @override
  String get importClassificationPayableQuestion =>
      'آپ اس قابل ادائیگی کو کیسے ریکارڈ کرنا چاہیں گے؟';

  @override
  String importClassificationPayableOptionPaidBy(String contact) {
    return '$contact نے میری طرف سے یہ خرچ اٹھایا۔';
  }

  @override
  String get importClassificationPayableOptionReceivedFrom =>
      'میں نے اسے قرض، ادھار یا پیشگی کے طور پر وصول کیا۔';

  @override
  String get type => 'قسم';

  @override
  String get remaining => 'باقی';

  @override
  String get daily => 'روزانہ';

  @override
  String get limitReached => 'حد ختم ہو گئی';

  @override
  String get proLabel => 'PRO';

  @override
  String get deleteItem => 'آئٹم حذف کریں';

  @override
  String get confirmDeleteItem => 'کیا آپ واقعی اس آئٹم کو حذف کرنا چاہتے ہیں؟';

  @override
  String sharePayableCompleted(String amount, String date, String link) {
    return 'اسلام علیکم!\n\n$date کو $amount کی ادائیگی مکمل ہو گئی ہے۔\n\nFlowKarobar میں سنک کریں:\n$link';
  }

  @override
  String sharePayablePending(String amount, String date, String link) {
    return 'میں نے آپ کے $amount دینے ہیں\nتاریخ: $date\n\nFlowKarobar میں دیکھیں:\n$link';
  }

  @override
  String shareReceivableReceived(String amount, String date, String link) {
    return 'اسلام علیکم!\n\n$date کو $amount کی ادائیگی موصول ہو گئی ہے۔\n\nFlowKarobar میں سنک کریں:\n$link';
  }

  @override
  String shareReceivablePending(String amount, String date, String link) {
    return 'وصول کرنے والی رقم: $amount\nتاریخ: $date\n\nFlowKarobar میں دیکھیں:\n$link';
  }

  @override
  String shareTransactionMessage(String amount, String date, String link) {
    return '$date کو $amount کا لین دین ریکارڈ کیا گیا۔\n\nFlowKarobar میں دیکھیں:\n$link';
  }

  @override
  String get shareViaWhatsApp => 'واٹس ایپ کے ذریعے شیئر کریں';

  @override
  String toContact(String name) {
    return 'کو $name';
  }

  @override
  String get chooseContact => 'رابطہ منتخب کریں';

  @override
  String get copyLink => 'لنک کاپی کریں';

  @override
  String get copyDeepLinkSubtitle => 'ڈیپ لنک کلپ بورڈ پر کاپی کریں';

  @override
  String get tapToSpeak => 'بولنے کے لیے ٹیپ کریں';

  @override
  String get listening => 'سن رہا ہوں...';

  @override
  String get whatWeHeard => 'ہم نے کیا سنا:';

  @override
  String get reParse => 'دوبارہ پارس کریں';

  @override
  String get smartExtraction => 'اسمارٹ نکالنا';

  @override
  String get basicExtraction => 'بنیادی نکالنا';

  @override
  String get addNow => 'ابھی شامل کریں';

  @override
  String get editAndAdd => 'ترمیم کریں اور شامل کریں';

  @override
  String get downloadNow => 'ابھی ڈاؤن لوڈ کریں';

  @override
  String get smartAiDownloadMessage =>
      'اسمارٹ خصوصیات کے لیے ایک بار ڈاؤن لوڈ (~100MB) کی ضرورت ہے۔ کیا آپ بہتر درستگی کے لیے ابھی ڈاؤن لوڈ کرنا چاہیں گے؟';

  @override
  String get smartParsingLimitReached =>
      'ماہانہ اسمارٹ پارسنگ کی حد ختم ہوگئی ہے۔ بنیادی نکالنے کا استعمال کر رہے ہیں۔';

  @override
  String get voiceTips =>
      'کہنے کی کوشش کریں: \'رات کے کھانے پر 500 خرچ کیے\' یا \'میں نے عثمان کو دوپہر کے کھانے کے لیے 100 دیے\'';

  @override
  String get proceed => 'آگے بڑھیں';

  @override
  String get hints => 'ہنٹس';

  @override
  String get voiceGuideTitle => 'وائس فریزنگ گائیڈ';

  @override
  String get voiceInstructionBasic =>
      'آپ سادہ اخراج موڈ استعمال کر رہے ہیں۔ اشارے پیغامات دیکھنے کے لیے یہاں ٹیپ کریں۔';

  @override
  String get voiceInstructionSmart =>
      'آپ سمارٹ اخراج استعمال کر رہے ہیں۔ مزید تجاویز کے لیے یہاں ٹیپ کریں۔';

  @override
  String get windowsDictationTip =>
      'ٹپ: ونڈوز پر، آپ نیچے دیے گئے ٹیکسٹ باکس پر کلک کر سکتے ہیں اور ونڈوز کے انتہائی درست بلٹ ان ڈکٹیشن ٹول کو استعمال کرنے کے لیے Win + H دبا سکتے ہیں!';

  @override
  String get includeTextAsDescription => 'ٹیکسٹ کو تفصیل کے طور پر شامل کریں';

  @override
  String get camera => 'کیمرہ';

  @override
  String get gallery => 'گیلری';

  @override
  String get scanningReceipt => 'رسید اسکین ہو رہی ہے...';

  @override
  String get noReceiptSelected => 'کوئی رسید منتخب نہیں کی گئی';

  @override
  String get reviewAndEdit => 'جائزہ لیں اور ترمیم کریں';

  @override
  String get merchantName => 'تاجر کا نام';

  @override
  String get totalAmount => 'کل رقم';

  @override
  String get proceedToAddTransaction => 'لین دین شامل کرنے کے لیے آگے بڑھیں';

  @override
  String errorPickingImage(String error) {
    return 'تصویر لینے میں غلطی: $error';
  }

  @override
  String errorScanningReceipt(String error) {
    return 'رسید اسکین کرنے میں غلطی: $error';
  }

  @override
  String get noCategoriesFound => 'کوئی زمرہ نہیں ملا';

  @override
  String get allContactsAddedToSplit => 'تمام رابطے پہلے سے تقسیم میں ہیں';

  @override
  String get paidRelationship => 'ادائیگی کا تعلق';

  @override
  String get paidFor => 'کے لیے ادا کیا';

  @override
  String get paidBy => 'کی طرف سے ادا کیا گیا';

  @override
  String get iWillReceiveBack => 'مجھے واپس ملے گا';

  @override
  String get someonePaidForMe => 'کسی نے میرے لیے ادائیگی کی';

  @override
  String get receivedRelationship => 'موصولی کا تعلق';

  @override
  String get iOwe => 'میرا قرض';

  @override
  String get receivedLoan => 'قرض موصول ہوا';

  @override
  String get receiveLater => 'بعد میں وصول کریں';

  @override
  String get schedulePattern => 'شیڈول پیٹرن';

  @override
  String get startDateOptional => 'شروع کی تاریخ (اختیاری)';

  @override
  String get endDateOptional => 'ختم ہونے کی تاریخ (اختیاری)';

  @override
  String get scheduleUpdated => 'شیڈول کامیابی سے اپ ڈیٹ ہو گیا';

  @override
  String get updateSchedule => 'شیڈول اپ ڈیٹ کریں';

  @override
  String get updating => 'اپ ڈیٹ ہو رہا ہے...';

  @override
  String get contactOptional => 'رابطہ (اختیاری)';

  @override
  String get pleaseSelectContactRelationship =>
      'براہ کرم اس تعلق کے لیے ایک رابطہ منتخب کریں';

  @override
  String get weekly => 'ہفتہ وار';

  @override
  String weeklyWithDays(String days) {
    return 'ہفتہ وار: $days';
  }

  @override
  String monthlyWithDay(String day) {
    return 'ماہانہ: $day';
  }

  @override
  String get schedules => 'شیڈولز';

  @override
  String get generate100DummyTransactions => '100 فرضی لین دین تیار کریں';

  @override
  String get generated100DummyTransactions => '100 فرضی لین دین تیار ہو گئے';

  @override
  String get errorLoadingTransactions => 'لین دین لوڈ کرنے میں غلطی';

  @override
  String get noSchedulesFound => 'کوئی شیڈول نہیں ملا';

  @override
  String get noMoreTransactions => 'مزید لین دین نہیں ہیں';

  @override
  String get scheduleDeleted => 'شیڈول کامیابی سے حذف ہو گیا';

  @override
  String get autoBadge => 'خودکار';

  @override
  String get remainingNetBalance => 'باقی خالص بیلنس';

  @override
  String get settleAll => 'تمام سیٹل کریں';

  @override
  String get bulkReceiveInBulk => 'بلک میں وصول کریں';

  @override
  String get bulkPayInBulk => 'بلک میں ادائیگی کریں';

  @override
  String get bulkProcessInBulk => 'بلک میں پروسیس کریں';

  @override
  String get bulkOffsetOpenPurchases => 'کھلی خریداریاں بھی آف سیٹ کریں';

  @override
  String get bulkOffsetOpenSales => 'کھلی فروخت بھی آف سیٹ کریں';

  @override
  String get bulkOffsetOppositeHint =>
      'پہلے دوسری طرف صاف کریں، پھر باقی بیلنس پر یہ رقم لگائیں۔';

  @override
  String get bulkSettlementAccountHint =>
      'ادائیگیاں اور آف سیٹ اسی اکاؤنٹ پر درج ہوں گے۔';

  @override
  String get bulkSettlementCompleted => 'بلک سیٹلمنٹ مکمل ہو گیا';

  @override
  String get cannotRestoreActiveCashbook =>
      'آپ فعال کاروبار میں ڈیٹا بحال نہیں کر سکتے۔ فائل لاک ختم کرنے کے لیے براہ کرم پہلے کسی دوسرے کاروبار پر سوئچ کریں۔';

  @override
  String get uncategorized => 'بغیر زمرہ';

  @override
  String get categoriesSummaryIncludeInTotal => 'کل میں شامل کریں';

  @override
  String get schedule => 'شیڈول';

  @override
  String get confirm => 'تصدیق کریں';

  @override
  String get emailLabel => 'ای میل';

  @override
  String get notesLabel => 'نوٹس';

  @override
  String get deleteContactTitle => 'رابطہ حذف کریں';

  @override
  String get deleteContactConfirmation =>
      'کیا آپ واقعی اس رابطے کو حذف کرنا چاہتے ہیں؟ اس سے منسلک تمام لین دین کی تاریخ حذف ہو جائے گی۔';

  @override
  String get information => 'معلومات';

  @override
  String get loading => 'لوڈنگ...';

  @override
  String get limitReachedTitle => 'حد تک پہنچ گئے';

  @override
  String get upgrade => 'اپ گریڈ کریں';

  @override
  String get summary => 'خلاصہ';

  @override
  String get splittedTransactions => 'تقسیم شدہ لین دین';

  @override
  String get balance => 'بیلنس';

  @override
  String get received => 'وصول کیا گیا';

  @override
  String get noTransactionsFound => 'کوئی لین دین نہیں ملا';

  @override
  String get noTransactionsInRange =>
      'اس تاریخ کی حد میں کوئی لین دین نہیں ہے۔';

  @override
  String get noPayablesInRange =>
      'اس تاریخ کی حد میں کوئی واجب الادا رقم نہیں ہے۔';

  @override
  String get noReceivablesInRange => 'اس تاریخ کی حد میں کوئی وصولی نہیں ہے۔';

  @override
  String get topCategoriesVisual => 'ٹاپ زمرہ جات (بصری)';

  @override
  String get incomeVsExpenseTrendVisual =>
      'آمدنی بمقابلہ اخراجات کا رجحان (بصری)';

  @override
  String get payableVsReceivableTrendVisual =>
      'واجب الادا بمقابلہ وصولی کا رجحان (بصری)';

  @override
  String get incomeShort => 'آمدنی:';

  @override
  String get shareTransaction => 'لین دین شیئر کریں';

  @override
  String get sharePaymentRequest => 'ادائیگی کی درخواست شیئر کریں';

  @override
  String get sharePaymentAcknowledgment => 'ادائیگی کا اعتراف شیئر کریں';

  @override
  String get openingWhatsApp => 'واٹس ایپ کھولا جا رہا ہے...';

  @override
  String get linkCopied => 'لنک کلپ بورڈ پر کاپی ہو گیا!';

  @override
  String get addToDashboard => 'ڈیش بورڈ میں شامل کریں';

  @override
  String get addedToDashboard => 'ڈیش بورڈ میں شامل کر دیا گیا';

  @override
  String get removeFromDashboard => 'ڈیش بورڈ سے ہٹائیں';

  @override
  String get pinToDashboard => 'ڈیش بورڈ پر پن کریں';

  @override
  String get unpinFromDashboard => 'ڈیش بورڈ سے ان پن کریں';

  @override
  String get pinnedToDashboard => 'ڈیش بورڈ پر پن ہو گیا';

  @override
  String get unpinnedFromDashboard => 'ڈیش بورڈ سے ان پن ہو گیا';

  @override
  String get reorderWidgetsOn => 'ویجٹ ترتیب دیں';

  @override
  String get reorderWidgetsOff => 'ترتیب ختم';

  @override
  String failedToShare(String error) {
    return 'شیئر کرنے میں ناکامی: $error';
  }

  @override
  String failedToCopyLink(String error) {
    return 'لنک کاپی کرنے میں ناکامی: $error';
  }

  @override
  String get expenseShort => 'اخراجات:';

  @override
  String suggestedLabel(String name) {
    return 'تجویز کردہ: $name';
  }

  @override
  String get deleteCashbookTitle => 'کاروبار حذف کریں';

  @override
  String get deletePermanently => 'مستقل طور پر حذف کریں';

  @override
  String get pleaseEnterValidAmount => 'براہ کرم درست رقم درج کریں';

  @override
  String get categoryEducation => 'تعلیم';

  @override
  String get categoryGift => 'تحفہ';

  @override
  String get statusPaid => 'ادا شدہ';

  @override
  String get statusReceived => 'وصول شدہ';

  @override
  String get statusSettled => 'تصفیہ شدہ';

  @override
  String get statusOverdue => 'واجب الادا';

  @override
  String get statusSent => 'بھیجا گیا';

  @override
  String get statusFailed => 'ناکام';

  @override
  String get payableTag => 'قابل ادائیگی';

  @override
  String get receivableTag => 'وصولی';

  @override
  String get receivedTag => 'وصول شدہ';

  @override
  String get paidTag => 'ادا شدہ';

  @override
  String get filterTransactionProcessed => 'مکمل شدہ';

  @override
  String get filterTransactionNotProcessed => 'نامکمل';

  @override
  String get currencyUSD => 'امریکی ڈالر (\$)';

  @override
  String get currencyINR => 'ہندوستانی روپیہ (₹)';

  @override
  String get currencyPKR => 'پاکستانی روپیہ (Rs)';

  @override
  String get inactive => 'غیر فعال';

  @override
  String get sundayShort => 'اتوار';

  @override
  String get mondayShort => 'پیر';

  @override
  String get tuesdayShort => 'منگل';

  @override
  String get wednesdayShort => 'بدھ';

  @override
  String get thursdayShort => 'جمعرات';

  @override
  String get fridayShort => 'جمعہ';

  @override
  String get saturdayShort => 'ہفتہ';

  @override
  String get from => 'سے';

  @override
  String get to => 'تک';

  @override
  String get willReceive => 'وصول ہوگا';

  @override
  String get selectSchedulePattern => 'شیڈول پیٹرن منتخب کریں';

  @override
  String get daysOfWeek => 'ہفتے کے دن';

  @override
  String get daysOfMonth => 'مہینے کے دن';

  @override
  String get sunday => 'اتوار';

  @override
  String get monday => 'پیر';

  @override
  String get tuesday => 'منگل';

  @override
  String get wednesday => 'بدھ';

  @override
  String get thursday => 'جمعرات';

  @override
  String get friday => 'جمعہ';

  @override
  String get saturday => 'ہفتہ';

  @override
  String get updateReceivable => 'وصولی اپ ڈیٹ کریں';

  @override
  String get newCashbook => 'نیا کاروبار';

  @override
  String get freeLimitReached => 'مفت حد ختم ہو گئی';

  @override
  String get cashbookNameHint => 'مثلاً دکان، گودام';

  @override
  String get selectIcon => 'آئیکن منتخب کریں';

  @override
  String get selectColor => 'رنگ منتخب کریں';

  @override
  String get updateCashbook => 'کاروبار اپ ڈیٹ کریں';

  @override
  String get noOtherCashbooks =>
      'کاپی کرنے کے لیے کوئی دوسرا کاروبار دستیاب نہیں ہے۔';

  @override
  String get selectSourceCashbook => 'ماخذ کاروبار منتخب کریں';

  @override
  String toTarget(String name) {
    return 'ہدف: $name';
  }

  @override
  String get whatToCopy => 'کیا کاپی کرنا ہے؟';

  @override
  String get userProfile => 'صارف کا پروفائل';

  @override
  String get userProfileDescription => 'نام, ای میل اور بنیادی معلومات';

  @override
  String get preferencesDescription => 'کرنسی اور تاریخ کے فارمیٹ کی ترتیبات';

  @override
  String get copyDateFormatAndFonts => 'تاریخ کا فارمیٹ اور فونٹس';

  @override
  String get copyDateFormatAndFontsSubtitle =>
      'ایپ کی زبان، ہر زبان کے فونٹ، تاریخ کا فارمیٹ اور رقوم کے لیے منتخب کرنسی';

  @override
  String get copyCurrenciesOption => 'کرنسیاں';

  @override
  String get copyCurrenciesOptionSubtitle =>
      'ماخذ کاروبار کی کرنسی کی تعریفیں (نام، علامت، کوڈ)';

  @override
  String get messageTemplatesDescription => 'واٹس ایپ میسج ٹیمپلیٹس';

  @override
  String get copyContacts => 'رابطے';

  @override
  String get copyContactsDescription => 'رابطے کے نام، فون نمبر اور ای میل';

  @override
  String get copyCategories => 'زمرے';

  @override
  String get copyCategoriesDescription =>
      'آمدنی اور اخراجات کے زمرے آئیکن اور رنگوں کے ساتھ';

  @override
  String get copyDashboardWidgets => 'ڈیش بورڈ ویجٹس';

  @override
  String get copyDashboardWidgetsDescription =>
      'ویجٹ لے آؤٹ، پرائیویسی اور مالی خلاصہ ٹوگلز، نیچے فوری ایکشن اور ڈیش بورڈ کی نمائش';

  @override
  String get copy => 'کاپی کریں';

  @override
  String get pleaseSelectSource => 'براہ کرم ماخذ کاروبار منتخب کریں';

  @override
  String get pleaseSelectAtLeastOne =>
      'براہ کرم کاپی کرنے کے لیے کم از کم ایک چیز منتخب کریں';

  @override
  String get preferencesCopied => 'ترجیحات کامیابی سے کاپی ہو گئیں';

  @override
  String errorCopyingPreferences(String error) {
    return 'ترجیحات کاپی کرنے میں غلطی: $error';
  }

  @override
  String get reset => 'ری سیٹ کریں';

  @override
  String get template => 'ٹیمپلیٹ';

  @override
  String get variables => 'متغیرات';

  @override
  String get close => 'بند کریں';

  @override
  String get dashboard => 'ڈیش بورڈ';

  @override
  String get error => 'غلطی';

  @override
  String get currencies => 'کرنسیاں';

  @override
  String get backup => 'بیک اپ';

  @override
  String get takeBackup => 'بیک اپ لیں';

  @override
  String get restoreOptionsTitle => 'ریسٹور کے اختیارات';

  @override
  String get restoreFromCloud => 'کلاؤڈ سے ریسٹور کریں';

  @override
  String get restoreFromCloudSubtitle => 'گوگل ڈرائیو سے ریسٹور کریں';

  @override
  String get restoreFromFileSubtitle => 'مقامی فائل سے ریسٹور کریں';

  @override
  String get backgroundRestoreStarted => 'ریسٹور پس منظر میں شروع ہو گیا';

  @override
  String restoreSuccessfulFor(String name) {
    return '$name کے لیے ریسٹور کامیاب رہا';
  }

  @override
  String get selectCloudFolder => 'کلاؤڈ فولڈر منتخب کریں';

  @override
  String get selectCloudFolderSubtitle =>
      'بیک اپ دیکھنے کے لیے کاروبار فولڈر منتخب کریں';

  @override
  String get noCloudFoldersFound => 'کوئی کلاؤڈ فولڈر نہیں ملا';

  @override
  String get premium => 'پریمیم';

  @override
  String get free => 'مفت';

  @override
  String get transactionAlreadyImported =>
      'لین دین پہلے ہی درآمد کیا جا چکا ہے';

  @override
  String get pleaseSelectContactLinked =>
      'براہ کرم منسلک لین دین کے لیے ایک رابطہ منتخب کریں';

  @override
  String get transactionLinkedAdded =>
      'لین دین منسلک کر دیا گیا اور کامیابی سے شامل ہو گیا';

  @override
  String get transactionAdded => 'لین دین کامیابی سے شامل ہو گیا';

  @override
  String createCategoryNamed(String name) {
    return '\"$name\" زمرہ بنائیں';
  }

  @override
  String get tapToAddCategory => 'اس زمرے کو شامل کرنے کے لیے ٹیپ کریں';

  @override
  String get frequent => 'اکثر';

  @override
  String get saving => 'محفوظ ہو رہا ہے...';

  @override
  String get transactionDeletedSuccessfully =>
      'لین دین کامیابی سے حذف کر دیا گیا';

  @override
  String get googleDrive => 'گوگل ڈرائیو';

  @override
  String get activeCashbook => 'فعال کاروبار';

  @override
  String get syncAndBackupApplyTo =>
      'نیچے دی گئی تمام سنک اور بیک اپ کارروائیاں صرف اسی کاروبار پر لاگو ہوتی ہیں۔';

  @override
  String get synchronization => 'سنکرونائزیشن';

  @override
  String get syncActive => 'سنک فعال ہے';

  @override
  String get syncDescription =>
      'سنکرونائزیشن چھوٹی تبدیلیوں کو ضم کر کے آپ کے ڈیٹا کو آپ کے تمام آلات پر اپ ڈیٹ رکھتا ہے۔ یہ تیز ہے اور خودکار طور پر چلتا ہے۔';

  @override
  String get syncNow => 'ابھی سنک کریں';

  @override
  String get syncTriggered => 'بیک گراؤنڈ میں سنک شروع ہو گیا ہے';

  @override
  String get autoSync => 'آٹو سنک';

  @override
  String get syncInterval => 'سنک کا وقفہ (گھنٹے)';

  @override
  String get hour => 'گھنٹہ';

  @override
  String get hours => 'گھنٹے';

  @override
  String localVersion(int version) {
    return 'مقامی ورژن: $version';
  }

  @override
  String cloudVersion(int version) {
    return 'کلاؤڈ ورژن: $version';
  }

  @override
  String lastSync(String time) {
    return 'آخری سنک: $time';
  }

  @override
  String get autoBackup => 'آٹو بیک اپ';

  @override
  String get manual => 'مینول';

  @override
  String get backupDescription =>
      'ایک مکمل بیک اپ آپ کے ڈیٹا بیس کا ایک مکمل اسنیپ شاٹ بناتا ہے۔ اسے تاریخی ریکارڈ یا بڑے مسائل سے نمٹنے کے لیے استعمال کریں۔';

  @override
  String get syncRecovery => 'سنک ریکوری';

  @override
  String get syncRecoveryDescription =>
      'اگر آپ نے سنک کی غلطی کو ٹھیک کرنے کے لیے اس بیک اپ کو بحال کیا ہے، تو آپ کو کلاؤڈ سنک کو اس ورژن پر ری سیٹ کرنا چاہیے۔ یہ اس بحال شدہ ڈیٹا کو \"سچائی کا ذریعہ\" بناتا ہے۔';

  @override
  String get resetCloudSync => 'کلاؤڈ سنک ری سیٹ کریں';

  @override
  String get syncManifestReset => 'سنک مینی فیسٹ کامیابی سے ری سیٹ ہو گیا';

  @override
  String failedToResetSync(String error) {
    return 'سنک ری سیٹ کرنے میں ناکامی: $error';
  }

  @override
  String get backupOptions => 'بیک اپ کے اختیارات';

  @override
  String get backupToCloud => 'کلاؤڈ پر بیک اپ لیں';

  @override
  String get backupToCloudSubtitle =>
      'اپنا ڈیٹا بیس گوگل ڈرائیو پر محفوظ طریقے سے محفوظ کریں';

  @override
  String get backupToFile => 'فائل میں بیک اپ لیں';

  @override
  String get backupToFileSubtitle =>
      'ڈیٹا بیس فائل کو اپنے آلے پر محفوظ کریں یا شیئر کریں';

  @override
  String get backupOptionsTitle => 'بیک اپ کا طریقہ منتخب کریں';

  @override
  String get restoreFromFile => 'فائل سے بحال کریں';

  @override
  String get clearData => 'ڈیٹا صاف کریں';

  @override
  String get orphan => 'غیر منسلک (Orphan)';

  @override
  String get orphanSubtitle => 'غیر منسلک یا غائب لین دین';

  @override
  String get clearOrphans => 'غیر منسلک فائلیں صاف کریں';

  @override
  String get clearOrphansConfirm =>
      'یہ مستقل طور پر ان تمام جسمانی فائلوں کو حذف کر دے گا جو کسی بھی فعال لین دین سے منسلک نہیں ہیں۔ یہ عمل واپس نہیں لیا جا سکتا۔';

  @override
  String get orphansCleared => 'غیر منسلک فائلیں کامیابی سے صاف ہو گئیں';

  @override
  String get linkOrphan => 'موجودہ اٹیچمنٹ کو لنک کریں';

  @override
  String get linkOrphanSubtitle =>
      'غیر منسلک یا یتیم دستاویزات میں سے انتخاب کریں';

  @override
  String get selectOrphans => 'یتیم دستاویزات منتخب کریں';

  @override
  String get linkSelected => 'منتخب شدہ لنک کریں';

  @override
  String get renameFile => 'فائل کا نام تبدیل کریں';

  @override
  String get fileName => 'فائل کا نام';

  @override
  String get enterFileName => 'براہ کرم فائل کا نام درج کریں';

  @override
  String get addCashbook => 'کاروبار شامل کریں';

  @override
  String get cashbookCreated => 'کاروبار کامیابی سے بن گیا';

  @override
  String get fontSelection => 'فونٹ کا انتخاب';

  @override
  String fontChanged(String fontName) {
    return 'فونٹ تبدیل کر کے $fontName کر دیا گیا ہے';
  }

  @override
  String get restoreToNewCashbookTitle => 'نئے کاروبار میں بحال کریں؟';

  @override
  String restoreToNewCashbookMessage(String cloudCashbookName) {
    return 'یہ بیک اپ $cloudCashbookName کا ہے۔ اسے بحال کرنے سے اس ڈیوائس پر اس کے ڈیٹا کے ساتھ ایک نیا کاروبار بن جائے گا۔';
  }

  @override
  String get overrideExistingCashbookTitle =>
      'موجودہ کاروبار کو اوور رائٹ کریں؟';

  @override
  String overrideExistingCashbookMessage(
      String cloudCashbookName, String activeCashbookName) {
    return 'یہ بیک اپ $cloudCashbookName کا ہے۔ اسے بحال کرنے سے آپ کے موجودہ فعال کاروبار $activeCashbookName کا ڈیٹا اوور رائٹ ہو جائے گا۔';
  }

  @override
  String restoreSuccessNew(String name) {
    return 'کاروبار $name کامیابی سے بن گیا۔ آپ اسے ہوم اسکرین سے تبدیل کر سکتے ہیں۔';
  }

  @override
  String get restoreOptionOverride => 'اوور رائٹ کریں';

  @override
  String get restoreOptionNewEntry => 'نئی انٹری';

  @override
  String get filters => 'فلٹرز';

  @override
  String get dateRange => 'تاریخ کی حد';

  @override
  String get transactionType => 'لین دین کی قسم';

  @override
  String get amountRange => 'رقم کی حد';

  @override
  String get minAmount => 'کم از کم رقم';

  @override
  String get maxAmount => 'زیادہ سے زیادہ رقم';

  @override
  String get applyFilters => 'فلٹرز لاگو کریں';

  @override
  String get filterByDueDate => 'واجب الادا تاریخ کے مطابق فلٹر کریں';

  @override
  String get notificationBackupSuccessTitle => 'بیک اپ کامیاب';

  @override
  String notificationBackupSuccessMessage(String name) {
    return 'گوگل ڈرائیو پر \"$name\" کا بیک اپ کامیابی سے لے لیا گیا ہے۔';
  }

  @override
  String get notificationSyncCompleteTitle => 'بیک گراؤنڈ سنک مکمل';

  @override
  String notificationSyncCompleteMessage(int count) {
    return 'بیک گراؤنڈ میں $count کاروبار کامیابی سے سنک ہو گئے ہیں۔';
  }

  @override
  String get cloudCashbooks => 'کلاؤڈ کاروبار';

  @override
  String get main => 'مین';

  @override
  String get cloudDb => 'کلاؤڈ ڈیٹا بیس';

  @override
  String get versions => 'ورژنز';

  @override
  String get local => 'مقامی';

  @override
  String get cloud => 'کلاؤڈ';

  @override
  String rows(int count) {
    return '$count قطاریں';
  }

  @override
  String get primeCloudWithLocal => 'مقامی کے ساتھ کلاؤڈ کو پرائم کریں';

  @override
  String get resetCloudVersion => 'کلاؤڈ ورژن ری سیٹ کریں';

  @override
  String resetCloudVersionMessage(Object version) {
    return 'یہ کلاؤڈ ورژن کو آپ کے مقامی ورژن ($version) کے مطابق کرنے پر مجبور کر دے گا۔\n\nاسے صرف اس صورت میں استعمال کریں جب آپ کا کلاؤڈ مینی فیسٹ خراب ہو یا آپ کے مقامی ڈیٹا کے ساتھ سنک نہ ہو۔';
  }

  @override
  String get resetNow => 'ابھی ری سیٹ کریں';

  @override
  String get cloudVersionResetSuccess => 'کلاؤڈ ورژن کامیابی سے ری سیٹ ہو گیا';

  @override
  String cloudVersionResetFailed(Object error) {
    return 'کلاؤڈ ورژن ری سیٹ کرنے میں ناکامی: $error';
  }

  @override
  String get syncIntervalLabel => 'سنک کا وقفہ';

  @override
  String get resetLocalSyncState => 'مقامی سنک کی حالت ری سیٹ کریں';

  @override
  String get resetLocalSyncMessage =>
      'یہ آپ کے تمام مقامی ریکارڈز کو \"غیر سنک\" کے طور پر نشان زد کرے گا اور آپ کے مقامی ورژن کو 0 پر ری سیٹ کر دے گا۔ اس کے بعد \"ابھی سنک کریں\" پر ٹیپ کرنے سے آپ کا تمام ڈیٹا کلاؤڈ پر دوبارہ اپ لوڈ ہو جائے گا۔\n\nاسے تب استعمال کریں جب آپ اپنے مقامی ڈیٹا کا مکمل دوبارہ سنک کرنا چاہتے ہیں۔';

  @override
  String get localSyncResetSuccess =>
      'مقامی سنک کی حالت کامیابی سے ری سیٹ ہو گئی';

  @override
  String get clearAllCloudData => 'تمام کلاؤڈ ڈیٹا صاف کریں';

  @override
  String get clearAllCloudDataMessage =>
      'یہ گوگل ڈرائیو سے آپ کے تمام فلو پیسہ بیک اپ اور سنکرونائزیشن ڈیٹا کو مستقل طور پر حذف کر دے گا۔ اس عمل کو واپس نہیں لیا جا سکتا۔\n\nکیا آپ واقعی تمام کلاؤڈ ڈیٹا صاف کرنا چاہتے ہیں؟';

  @override
  String get cloudDataClearedSuccess => 'تمام کلاؤڈ ڈیٹا کامیابی سے صاف ہو گیا';

  @override
  String get clearNow => 'ابھی صاف کریں';

  @override
  String get upcomingSyncDeltas => 'آنے والے سنک ڈیلٹا';

  @override
  String get recentSyncDeltas => 'حالیہ سنک ڈیلٹا';

  @override
  String get manifestContentLocked => 'مینی فیسٹ مواد (مقفل)';

  @override
  String get deltaContent => 'ڈیلٹا مواد';

  @override
  String get refreshStatus => 'اسٹیٹس ری فریش کریں';

  @override
  String get refreshBackups => 'بیک اپ ری فریش کریں';

  @override
  String get locked => 'مقفل';

  @override
  String lockedWithTime(int minutes) {
    return 'مقفل ($minutes منٹ)';
  }

  @override
  String get payableOverdue => 'واجب الادا رقم کی میعاد ختم';

  @override
  String payableOverdueMessage(String description, String date) {
    return '$description کی ادائیگی $date کو واجب الادا تھی';
  }

  @override
  String get receivableOverdue => 'وصولی کی میعاد ختم';

  @override
  String receivableOverdueMessage(String description, String date) {
    return '$description کی ادائیگی $date کو واجب الادا تھی';
  }

  @override
  String get upcomingPayable => 'آنے والی ادائیگی';

  @override
  String upcomingPayableMessage(String description, String date) {
    return '$description کی ادائیگی کل ($date) واجب الادا ہے';
  }

  @override
  String get upcomingReceivable => 'آنے والی وصولی';

  @override
  String upcomingReceivableMessage(String description, String date) {
    return '$description کی ادائیگی کل ($date) واجب الادا ہے';
  }

  @override
  String get urgent => 'فوری';

  @override
  String get deleteCloudCashbook => 'کلاؤڈ کاروبار حذف کریں؟';

  @override
  String deleteCloudCashbookMessage(String name) {
    return 'کیا آپ واقعی گوگل ڈرائیو سے \"$name\" کو حذف کرنا چاہتے ہیں؟ یہ اس کے تمام بیک اپ اور سنک ڈیٹا کو حذف کر دے گا۔ اس عمل کو واپس نہیں لیا جا سکتا۔';
  }

  @override
  String get cloudCashbookDeletedSuccess =>
      'کلاؤڈ کاروبار کامیابی سے حذف کر دیا گیا';

  @override
  String get myShare => 'میرا حصہ';

  @override
  String get split => 'تقسیم کریں';

  @override
  String get contactShare => 'رابطے کا حصہ';

  @override
  String get othersShare => 'دوسروں کا حصہ';

  @override
  String get myShareSuffix => ' (میرا حصہ)';

  @override
  String get othersShareSuffix => ' (دوسروں کا حصہ)';

  @override
  String get splitBill => 'بل تقسیم کریں';

  @override
  String get includeMe => 'مجھے شامل کریں';

  @override
  String get splittedBill => 'تقسیم شدہ بل';

  @override
  String get me => 'میں';

  @override
  String get distributeEqually => 'برابر تقسیم کریں';

  @override
  String get totalPercentage => 'کل فیصد';

  @override
  String get lockShare => 'حصہ لاک کریں';

  @override
  String get unlockShare => 'حصہ ان لاک کریں';

  @override
  String get customAmount => 'کسٹم رقم';

  @override
  String get percentage => 'فیصد';

  @override
  String get remainingAmount => 'باقی رقم';

  @override
  String get totalMustBe100 => 'کل 100% ہونا چاہیے';

  @override
  String get totalMustMatch => 'کل رقم ٹرانزیکشن کی رقم کے برابر ہونی چاہیے';

  @override
  String get sameDay => 'اسی دن';

  @override
  String inDays(int days) {
    return '$days دنوں میں';
  }

  @override
  String daysAgoRelative(int days) {
    return '$days دن پہلے';
  }

  @override
  String get pickActualDate => 'اصل تاریخ منتخب کریں';

  @override
  String relativeDateAfterXDays(String days) {
    return 'نسبتی تاریخ ($days دنوں کے بعد)';
  }

  @override
  String get enterDaysFromTransaction =>
      'لین دین کی تاریخ سے دنوں کی تعداد درج کریں:';

  @override
  String get enterDaysFromStart => 'شروع کی تاریخ سے دنوں کی تعداد درج کریں:';

  @override
  String get daysHint => 'مثلاً 15';

  @override
  String get daysSuffix => 'دن';

  @override
  String get status => 'حالت';

  @override
  String get payableVsReceivableTrend => 'قابل ادائیگی بمقابلہ قابل وصول رجحان';

  @override
  String get categoryDetails => 'زمرہ کی تفصیلات';

  @override
  String get netIncome => 'خالص آمدنی';

  @override
  String get netExpenses => 'خالص اخراجات';

  @override
  String get categoriesAggregateTitle => 'تمام زمرے';

  @override
  String get syncStatusTitle => 'سنک کی حالت';

  @override
  String changesToPush(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تبدیلیاں پش کرنے کے لیے',
      one: '1 تبدیلی پش کرنے کے لیے',
    );
    return '$_temp0';
  }

  @override
  String get changes => 'تبدیلیاں';

  @override
  String get updatesAvailable => 'کلاؤڈ پر اپ ڈیٹس دستیاب ہیں';

  @override
  String get oneUpdateAvailable => 'کلاؤڈ پر 1 اپ ڈیٹ دستیاب ہے';

  @override
  String multipleUpdatesAvailable(int count) {
    return 'کلاؤڈ پر $count اپ ڈیٹس دستیاب ہیں';
  }

  @override
  String get dataSynced => 'ڈیٹا سنک ہو گیا ہے';

  @override
  String get syncAlreadyInProgress => 'سنک پہلے سے جاری ہے';

  @override
  String get syncDelayedRetryShortly => 'سنک مؤخر – جلد دوبارہ کوشش ہوگی';

  @override
  String get premiumRequiredForSync => 'کلاؤڈ سنک کے لیے پریمیم درکار ہے';

  @override
  String get signInRequiredForSync =>
      'سنک کرنے کے لیے گوگل کے ساتھ سائن ان کریں';

  @override
  String get clearCloud => 'کلاؤڈ صاف کریں';

  @override
  String get clearCloudTitle => 'کلاؤڈ ڈیٹا صاف کریں';

  @override
  String clearCloudMessage(Object name) {
    return 'منتخب کریں کہ آپ \"$name\" کے لیے کون سا کلاؤڈ ڈیٹا صاف کرنا چاہتے ہیں۔';
  }

  @override
  String get clearBackups => 'تمام بیک اپ صاف کریں';

  @override
  String get clearBackupsSubtitle =>
      'گوگل ڈرائیو سے مکمل ڈیٹا بیس اسنیپ شاٹس حذف کرتا ہے';

  @override
  String get clearDocuments => 'دستاویزات کا بیک اپ صاف کریں';

  @override
  String get clearDocumentsSubtitle =>
      'گوگل ڈرائیو سے تمام دستاویزات کی زپ فائلیں حذف کرتا ہے';

  @override
  String get clearSyncHistory => 'سنک ہسٹری صاف کریں';

  @override
  String get clearSyncHistorySubtitle =>
      'سنک مینی فیسٹ کو ری سیٹ کرتا ہے اور ڈیلٹا فائلیں حذف کرتا ہے';

  @override
  String get clearSelectedCloudData => 'منتخب ڈیٹا صاف کریں';

  @override
  String get cloudDataCleared => 'منتخب کردہ کلاؤڈ ڈیٹا کامیابی سے صاف ہو گیا';

  @override
  String get deleteLocalOnlyNote =>
      'نوٹ: آپ کے کلاؤڈ بیک اپ اور سنک ڈیٹا گوگل ڈرائیو پر محفوظ رہیں گے۔';

  @override
  String get alsoClearCloud => 'کلاؤڈ بیک اپ بھی صاف کریں';

  @override
  String get clearCloudSubtitle =>
      'صرف اسی کاروبار کے لیے گوگل ڈرائیو سے ہسٹری صاف کرتا ہے';

  @override
  String get addCloudCashbook => 'کلاؤڈ کاروبار شامل کریں';

  @override
  String get addFromCloud => 'کلاؤڈ سے شامل کریں';

  @override
  String get alreadyOnThisDevice => 'پہلے سے اس آلے پر موجود ہے';

  @override
  String get noCloudBusinessesFound => 'گوگل ڈرائیو میں کوئی کاروبار نہیں ملا۔';

  @override
  String get bulkProcessConfirmation =>
      'کیا آپ واقعی اس رابطے کے لیے تمام بقایا آئٹمز پروسیس کرنا چاہتے ہیں؟';

  @override
  String get accountChangedTitle => 'Google Drive اکاؤنٹ تبدیل ہو گیا';

  @override
  String accountChangedMessage(String oldEmail, String newEmail) {
    return 'آپ نے پہلے $oldEmail کے ساتھ سنک کیا تھا، لیکن اب $newEmail میں لاگ ان ہیں۔\n\nڈیٹا کے تصادم کو روکنے کے لیے، آپ کا ڈیٹا اس نئی ڈرائیو کے ساتھ اس وقت تک درست طریقے سے سنک نہیں ہوگا جب تک آپ موجودہ کلاؤڈ ڈیٹا کو صاف نہیں کرتے۔\n\nبراہ کرم کاروبار اسکرین پر جائیں، اپنے کاروبار پر مینو (⋮) کو تھپتھپائیں، اور \'کلاؤڈ صاف کریں\' کو منتخب کریں۔';
  }

  @override
  String get understood => 'سمجھ گیا';

  @override
  String get premiumExpiredSyncPaused =>
      'آپ کی پریمیم سبسکرپشن ختم ہو گئی ہے۔ کلاؤڈ سنک روک دیا گیا ہے اور آپ کو Google Drive سے لاگ آؤٹ کر دیا گیا ہے۔';

  @override
  String get loggedOutSyncPaused =>
      'لاگ آؤٹ ہو گیا۔ بیک گراؤنڈ سنک روک دیا گیا ہے۔';

  @override
  String get signOutSyncConfirmMessage =>
      'سائن آؤٹ کرنے سے بیک گراؤنڈ سنک رک جائے گا۔ جاری رکھیں؟';

  @override
  String get scenarioHelpTitle => 'کس قسم کا لین دین؟';

  @override
  String get autoSuggest => 'خود کار تجویز';

  @override
  String get scenarioPaidForMeal => 'دوست کے لنچ/کھانے کی ادائیگی کی';

  @override
  String get scenarioBoughtForSomeone =>
      'کسی کے لیے کچھ خریدا (وہ واپس دیں گے)';

  @override
  String get scenarioLentMoney => 'ساتھی/خاندان کو پیسے ادھار دیے';

  @override
  String get scenarioPaidBillForSomeone => 'کسی کی طرف سے بل کی ادائیگی کی';

  @override
  String get scenarioSplitYouPaid => 'بانٹ – آپ نے پورا دیا، دوسرے واپس دیں گے';

  @override
  String get scenarioFriendPaidMeal => 'دوست نے آپ کے لنچ کی ادائیگی کی';

  @override
  String get scenarioSomeonePaidBill => 'کسی اور نے بل دیا (آپ واپس دیں گے)';

  @override
  String get scenarioColleaguePaidForYou =>
      'ساتھی/خاندان نے آپ کے لیے دیا (آپ واپس دیں گے)';

  @override
  String get scenarioSplitTheyPaid => 'بانٹ – دوسروں نے آپ کا حصہ دیا';

  @override
  String get scenarioPaySomeoneForServices =>
      'کسی کو خدمات کے لیے ادائیگی کرنی ہے';

  @override
  String get scenarioBorrowedCash => 'کسی سے نقد ادھار لیا';

  @override
  String get scenarioLoanReceived => 'قرض وصول ہوا (واپس دینا ہے)';

  @override
  String get scenarioBorrowedFromContact => 'دوست/خاندان سے پیسے ادھار لیے';

  @override
  String get scenarioSalaryAdvance => 'آجر سے ایڈوانس ملا (کٹے گا)';

  @override
  String get scenarioReceivedToRepay => 'پیسے ملے جو واپس دیں گے';

  @override
  String get scenarioSalaryPending => 'تنخواہ وصول ہونا باقی';

  @override
  String get scenarioClientPaymentPending => 'کلائنٹ سے ادائیگی (زیر التوا)';

  @override
  String get scenarioPaymentPending => 'دوست/خاندان واپس دیں گے';

  @override
  String get scenarioRentPending => 'کرایہ وصول ہونا باقی';

  @override
  String get scenarioSalePending => 'کچھ بیچا – ادائیگی زیر التوا';

  @override
  String get scenarioInvoicePending => 'انوائس ابھی ادا نہیں ہوئی';

  @override
  String get scenarioPersonalExpense => 'ذاتی خرچ / خریداری';

  @override
  String get scenarioBillPaid => 'بل / یٹیلیٹی ادائیگی';

  @override
  String get scenarioSubscription => 'سبسکرپشن / رکنیت';

  @override
  String get scenarioSalaryReceived => 'تنخواہ وصول ہوئی';

  @override
  String get scenarioFreelanceIncome => 'فری لانس / اضافی آمدنی';

  @override
  String get scenarioGiftReceived => 'تحفہ / بونس وصول ہوا';

  @override
  String get scenarioRefundReceived => 'واپسی وصول ہوئی';

  @override
  String get accounts => 'اکاؤنٹس';

  @override
  String get account => 'اکاؤنٹ';

  @override
  String get addAccount => 'اکاؤنٹ شامل کریں';

  @override
  String get editAccount => 'اکاؤنٹ ترمیم کریں';

  @override
  String get accountName => 'اکاؤنٹ کا نام';

  @override
  String get accountType => 'اکاؤنٹ کی قسم';

  @override
  String get cash => 'نقد';

  @override
  String get bank => 'بینک';

  @override
  String get savings => 'بچت';

  @override
  String get creditCard => 'کریڈٹ کارڈ';

  @override
  String get openingBalance => 'ابتدائی بیلنس';

  @override
  String get openingBalanceDues => 'ابتدائی بیلنس (واجبات)';

  @override
  String get openingDate => 'شروع کی تاریخ';

  @override
  String get creditLimit => 'کریڈٹ حد';

  @override
  String get billingCycleDay => 'بلنگ سائیکل دن';

  @override
  String get paymentDueDays => 'ادائیگی کی آخری تاریخ (سائیکل کے بعد دن)';

  @override
  String get linkedPaymentAccount => 'منسلک ادائیگی اکاؤنٹ';

  @override
  String get linkedPaymentAccountHint =>
      'خودکار ادائیگی یاددہانی کے لیے اکاؤنٹ';

  @override
  String get accountCreated => 'اکاؤنٹ کامیابی سے بنایا گیا';

  @override
  String get accountUpdated => 'اکاؤنٹ کامیابی سے اپڈیٹ ہوا';

  @override
  String get accountDeleted => 'اکاؤنٹ کامیابی سے حذف ہوا';

  @override
  String get deleteAccountConfirmation =>
      'کیا آپ اس اکاؤنٹ کو حذف کرنا چاہتے ہیں؟ اس سے منسلک لین دین حذف نہیں ہوں گے۔';

  @override
  String get noAccounts => 'کوئی اکاؤنٹ نہیں';

  @override
  String get noAccountsDescription =>
      'بیلنس ٹریک کرنے کے لیے اپنے نقد، بینک یا کارڈ اکاؤنٹس شامل کریں';

  @override
  String get creditCardNotAllowedForReceive =>
      'کریڈٹ کارڈ یہاں استعمال نہیں ہو سکتا۔ نقد، بینک یا بچت اکاؤنٹ شامل کریں یا منتخب کریں۔';

  @override
  String get outstanding => 'واجب الادا';

  @override
  String get availableCredit => 'دستیاب کریڈٹ';

  @override
  String get creditBalance => 'کریڈٹ بیلنس';

  @override
  String get billed => 'بل شدہ';

  @override
  String get unbilled => 'غیر بل شدہ';

  @override
  String get transferMoney => 'رقم منتقل کریں';

  @override
  String get fromAccount => 'اکاؤنٹ سے';

  @override
  String get toAccount => 'اکاؤنٹ میں';

  @override
  String get transferCreated => 'ٹرانسفر کامیابی سے درج ہوا';

  @override
  String get selectAccount => 'اکاؤنٹ منتخب کریں';

  @override
  String get noAccount => 'کوئی اکاؤنٹ نہیں';

  @override
  String get pendingTransactions => 'زیر التوا لین دین';

  @override
  String get payFrom => 'کس سے ادا کریں';

  @override
  String get receiveInto => 'یہاں وصول کریں';

  @override
  String get settlementAccount => 'سیٹلمنٹ اکاؤنٹ';

  @override
  String get setAccount => 'اکاؤنٹ سیٹ کریں';

  @override
  String get combineBalances => 'بیلنس یکجا کریں';

  @override
  String get selectedTotal => 'منتخب کل';

  @override
  String get selectAccountsToCombine =>
      'مشترکہ بیلنس دیکھنے کے لیے اکاؤنٹس منتخب کریں';

  @override
  String get accountPickerInfoMessage =>
      'صرف ان لین دین پر لاگو ہوتا ہے جن کا اکاؤنٹ مقرر نہیں';

  @override
  String get settlementContinueWithoutAccount => 'لین دین کا اصل اکاؤنٹ رکھیں';

  @override
  String get negativeBalanceWarning =>
      'اس سے آپ کا نقد بیلنس صفر سے نیچے چلا جائے گا';

  @override
  String paymentDueNotification(String amount, int days) {
    return 'کریڈٹ کارڈ ادائیگی $amount $days دنوں میں واجب ہے';
  }

  @override
  String paymentDueTodayNotification(String amount) {
    return 'کریڈٹ کارڈ ادائیگی $amount آج واجب ہے';
  }

  @override
  String paymentOverdueNotification(String amount, int days) {
    return 'کریڈٹ کارڈ ادائیگی $amount $days دن سے زیادہ ہے';
  }

  @override
  String get orderPayments => 'ادائیگیاں';

  @override
  String get noOrderPayments => 'ابھی تک کوئی ادائیگی درج نہیں ہوئی';

  @override
  String get correctPayment => 'ادائیگی درست کریں';

  @override
  String get paymentCorrected => 'ادائیگی درست کر دی گئی';

  @override
  String get deletePayment => 'ادائیگی حذف کریں';

  @override
  String get paymentDeleted => 'ادائیگی حذف کر دی گئی';

  @override
  String get confirmDeletePayment =>
      'یہ ادائیگی حذف کریں؟ آرڈر کا بقایا اپ ڈیٹ ہو جائے گا۔';

  @override
  String paymentExceedsBalance(String max) {
    return 'رقم باقی بقایا ($max) سے زیادہ نہیں ہو سکتی';
  }

  @override
  String get recordPayment => 'ادائیگی درج کریں';

  @override
  String get accountBalance => 'اکاؤنٹ بیلنس';

  @override
  String get noAccountSelected => 'کوئی اکاؤنٹ منتخب نہیں';

  @override
  String get selectPaymentAccount => 'ادائیگی اکاؤنٹ منتخب کریں';

  @override
  String get dayOfMonth => 'مہینے کا دن';

  @override
  String get howMuchDoYouOwe => 'اس کارڈ پر آپ اس وقت کتنا واجب الادا ہیں؟';

  @override
  String get transferBetweenAccounts => 'اکاؤنٹس کے درمیان منتقلی';

  @override
  String get sameAccountError => 'ماخذ اور منزل اکاؤنٹ ایک نہیں ہو سکتے';

  @override
  String get transfers => 'ٹرانسفر';

  @override
  String get recentTransfers => 'حالیہ منتقلیاں';

  @override
  String get noTransfers => 'ابھی تک کوئی منتقلی نہیں';

  @override
  String transferFromTo(String from, String to) {
    return '$from → $to';
  }

  @override
  String get accountNotFound => 'اکاؤنٹ نہیں ملا';

  @override
  String get deleteAccount => 'اکاؤنٹ حذف کریں';

  @override
  String get deleteAccountConfirm =>
      'کیا آپ واقعی یہ اکاؤنٹ حذف کرنا چاہتے ہیں؟ اس سے منسلک لین دین حذف نہیں ہوں گے۔';

  @override
  String get outstandingBalance => 'واجب الادا بیلنس';

  @override
  String get currentBalance => 'موجودہ بیلنس';

  @override
  String get amountDue => 'واجب الادا رقم';

  @override
  String get unbilledAmount => 'غیر بلڈ رقم';

  @override
  String get creditUsed => 'استعمال شدہ کریڈٹ';

  @override
  String get creditCards => 'کریڈٹ کارڈز';

  @override
  String get netWorth => 'اکاؤنٹ بیلنس';

  @override
  String get netWorthOverview => 'خالص مالیت';

  @override
  String get totalAssets => 'کل اثاثے';

  @override
  String get totalLiabilities => 'کل واجبات';

  @override
  String get available => 'دستیاب';

  @override
  String get due => 'واجب الادا';

  @override
  String get pleaseEnterAccountName => 'براہ کرم اکاؤنٹ کا نام درج کریں';

  @override
  String get appearance => 'ظاہری شکل';

  @override
  String get saveChanges => 'تبدیلیاں محفوظ کریں';

  @override
  String get icon => 'آئیکن';

  @override
  String get creditCardDetails => 'کریڈٹ کارڈ کی تفصیلات';

  @override
  String get pleaseSelectBothAccounts =>
      'براہ کرم ماخذ اور منزل دونوں اکاؤنٹ منتخب کریں';

  @override
  String get recordTransfer => 'منتقلی درج کریں';

  @override
  String get descriptionOptional => 'تفصیل (اختیاری)';

  @override
  String dayLabel(int day) {
    return 'دن $day';
  }

  @override
  String get openTransactionsForAccount =>
      'اس اکاؤنٹ کے لین دین دیکھنے کے لیے تھپتھپائیں';

  @override
  String get payBill => 'بل ادا کریں';

  @override
  String get customPayment => 'اپنی مرضی کی ادائیگی';

  @override
  String get customPaymentHint => 'اپنی مرضی کی رقم درج کریں';

  @override
  String payingAmount(String amount) {
    return '$amount ادا کر رہے ہیں';
  }

  @override
  String get noBankAccountsToPayFrom =>
      'ادائیگی کے لیے کوئی بینک یا بچت اکاؤنٹ دستیاب نہیں';

  @override
  String get accountsOverview => 'اکاؤنٹس کا جائزہ';

  @override
  String get balanceDistribution => 'بیلنس تقسیم';

  @override
  String get accountFlowSummary => 'اکاؤنٹ کیش فلو';

  @override
  String get creditUtilisation => 'کریڈٹ استعمال';

  @override
  String get openingBalanceLabel => 'ابتدائی';

  @override
  String get closingBalanceLabel => 'آخری';

  @override
  String transferFromAnalytics(String account) {
    return '$account سے';
  }

  @override
  String transferToAnalytics(String account) {
    return '$account کو';
  }

  @override
  String get unknownAccount => 'دوسرا اکاؤنٹ';

  @override
  String get noAccountActivity => 'اس مدت میں کوئی اکاؤنٹ سرگرمی نہیں';

  @override
  String get noTransferActivity => 'اس مدت میں کوئی ٹرانسفر نہیں';

  @override
  String creditUsedOf(String used, String limit) {
    return '$limit میں سے $used استعمال';
  }

  @override
  String get inflow => 'آمد';

  @override
  String get outflow => 'اخراج';

  @override
  String get netFlow => 'خالص بہاؤ';

  @override
  String get showDetails => 'تفصیلات دیکھیں';

  @override
  String get customiseSections => 'سیکشن ترتیب دیں';

  @override
  String get selectAll => 'سب منتخب کریں';

  @override
  String get deselectAll => 'سب ہٹائیں';

  @override
  String get moreOptions => 'مزید اختیارات';

  @override
  String get moreOptionsHint => 'مؤخر ادائیگی';

  @override
  String get moreOptionsLendingNote =>
      'تجارتی کریڈٹ کے لیے غیر ادا شدہ فروخت یا خریداری استعمال کریں۔ یہ اختیارات مؤخر ادائیگی کے لیے ہیں۔';

  @override
  String get moreOptionsScheduleHint => 'اس نقد اندراج کو شیڈول پر دہرائیں';

  @override
  String get deferredPayment => 'مؤخر';

  @override
  String get deferredPaymentExpenseSubtitle => 'بعد میں ادائیگی کریں';

  @override
  String get deferredPaymentIncomeSubtitle => 'بعد میں وصول کریں';

  @override
  String get processed => 'مکمل';

  @override
  String get processedImmediately => 'فوری ادائیگی ہوئی';

  @override
  String get doubleTapForDetails => 'تفصیلات کے لیے دو بار تھپتھپائیں';

  @override
  String get receivedImmediately => 'فوری موصول ہوئی';

  @override
  String get processedOn => 'مکمل تاریخ';

  @override
  String get paidOnRowLabel => 'ادا کی تاریخ';

  @override
  String get receivedOnRowLabel => 'وصول کی تاریخ';

  @override
  String get paidForSubtitle => 'میں نے ادائیگی کی، واپس ملے گی';

  @override
  String get paidBySubtitle => 'کسی نے میری طرف سے ادائیگی کی';

  @override
  String get willReceiveSubtitle => 'متوقع، ابھی موصول نہیں ہوئی';

  @override
  String get receivedFromSubtitle => 'موصول ہوئی، واپس کرنی ہے';

  @override
  String get spendingBudget => 'خرچ بجٹ';

  @override
  String get savingsTarget => 'بچت ہدف';

  @override
  String get setBudget => 'بجٹ سیٹ کریں';

  @override
  String get editBudget => 'بجٹ میں ترمیم';

  @override
  String get setTarget => 'ہدف سیٹ کریں';

  @override
  String get editTarget => 'ہدف میں ترمیم';

  @override
  String get monthlyBudget => 'ماہانہ بجٹ';

  @override
  String get quarterlyBudget => 'سہ ماہی بجٹ';

  @override
  String get yearlyBudget => 'سالانہ بجٹ';

  @override
  String get overallBudget => 'مجموعی بجٹ';

  @override
  String get overallBudgetProgress => 'مجموعی بجٹ کی پیشرفت';

  @override
  String get overallTargetProgress => 'مجموعی ہدف کی پیشرفت';

  @override
  String get monthlyTarget => 'ماہانہ ہدف';

  @override
  String get quarterlyTarget => 'سہ ماہی ہدف';

  @override
  String get yearlyTarget => 'سالانہ ہدف';

  @override
  String get overallTarget => 'مجموعی ہدف';

  @override
  String get overallNetAmount => 'مجموعی خالص رقم';

  @override
  String get providedPeriod => 'مقررہ مدت';

  @override
  String get overall => 'مجموعی';

  @override
  String get spendingBudgetDescription =>
      'کیلنڈر ماہ، سہ ماہی، سال یا مجموعی طور پر اختیاری خرچ کی حد۔';

  @override
  String get savingsTargetDescription =>
      'کیلنڈر ماہ، سہ ماہی، سال یا مجموعی طور پر اختیاری بچت کے اہداف۔';

  @override
  String get budgetSaved => 'بجٹ محفوظ ہو گیا';

  @override
  String get targetSaved => 'ہدف محفوظ ہو گیا';

  @override
  String budgetRemainingOf(String remaining, String total) {
    return '$total میں سے $remaining باقی';
  }

  @override
  String budgetOverBy(String amount) {
    return 'بجٹ سے $amount زائد';
  }

  @override
  String towardSavingsTarget(String amount) {
    return 'ہدف کی طرف $amount';
  }

  @override
  String get customCategoryBadge => 'حسب ضرورت زمرہ';

  @override
  String get budgetBarUsed => 'استعمال';

  @override
  String get budgetBarProgress => 'پیشرفت';

  @override
  String get categoryRefund => 'رقم کی واپسی';

  @override
  String get showQuickActionButton => 'فوری کارروائی کا بٹن دکھائیں';

  @override
  String get showQuickActionButtonDesc =>
      'نیچے والی پٹی میں مرکزی بنائیں بٹن دکھائیں';

  @override
  String get showDashboardWidgetArea => 'ڈیش بورڈ ویجٹ دکھائیں';

  @override
  String get showDashboardWidgetAreaDesc =>
      'ڈیش بورڈ پر حسب ضرورت ویجٹ سیکشن دکھائیں';

  @override
  String get noWidgetsOnDashboard => 'ڈیش بورڈ پر کوئی ویجٹ نہیں ہے';

  @override
  String get switchCashbook => 'کاروبار تبدیل کریں';

  @override
  String get switchText => 'تبدیل کریں';

  @override
  String get totalIncome => 'کل آمدنی';

  @override
  String get totalExpenses => 'کل اخراجات';

  @override
  String get featureUnlimitedAccountsTitle => 'لامحدود اکاؤنٹس';

  @override
  String get featureUnlimitedAccountsDesc =>
      'اپنے تمام بیلنس کو ایک جگہ پر ٹریک کرنے کے لیے متعدد بینک اکاؤنٹس، کیش والٹس اور کریڈٹ کارڈز شامل کریں۔';

  @override
  String get featureCategoryBudgetsTitle => 'زمرہ بجٹ';

  @override
  String get featureCategoryBudgetsDesc =>
      'کسی بھی زمرے کے لیے ماہانہ، سہ ماہی یا سالانہ خرچ کی حد اور بچت کے اہداف مقرر کریں۔';

  @override
  String get featurePurchaseToSaleTitle => 'خریداری سے فروخت تک';

  @override
  String get featurePurchaseToSaleDesc =>
      'پوری دکان کا عمل چلائیں: خریداری، فروخت، انوائس اور وصولی۔ مفت صارف خریداری اور سادہ مصنوعات بنا سکتے ہیں۔';

  @override
  String get featureSellingProductsTitle => 'فروخت کی مصنوعات';

  @override
  String get featureSellingProductsDesc =>
      'اسٹاک مصنوعات سے فروخت کی پیشکشیں اور بنڈل بنائیں، پھر انہیں آرڈرز پر بیچیں۔';

  @override
  String get featureCatalogsTitle => 'کیٹلاگ اور قیمت کی فہرستیں';

  @override
  String get featureCatalogsDesc =>
      'گاہک کی قیمت کی فہرستیں بنائیں، کیٹلاگ تفویض کریں اور کیٹلاگ قیمتوں پر فروخت کریں۔';

  @override
  String get featureProductionTitle => 'پروڈکشن اور ترکیبیں';

  @override
  String get featureProductionDesc =>
      'ترکیبیں بنائیں، پروڈکشن آرڈرز چلائیں اور خام مال کو تیار اسٹاک میں تبدیل کریں۔';

  @override
  String get featureStockManagementTitle => 'مکمل اسٹاک انتظام';

  @override
  String get featureStockManagementDesc =>
      'لاٹس، بیجز، ابتدائی اسٹاک اور ایڈجسٹمنٹ کا انتظام کریں۔ مفت صارف خریداری آرڈر سے بنا اسٹاک دیکھ سکتے ہیں۔';

  @override
  String get onDashboard => 'ڈیش بورڈ پر';

  @override
  String get widgets => 'وجیٹس';

  @override
  String get showMore => 'مزید دکھائیں';

  @override
  String get showLess => 'کم دکھائیں';

  @override
  String get others => 'دیگر';

  @override
  String get onboardingWelcomeTitle => 'FlowKarobar میں خوش آمدید';

  @override
  String get onboardingWelcomeBody =>
      'آپ کا مکمل ذاتی مالیات اور کیش فلو مینیجر۔ آسانی، درستگی اور اس ذہنی سکون کے ساتھ اپنے پیسوں پر قابو پائیں کہ آپ کا ڈیٹا مکمل طور پر محفوظ اور نجی ہے۔';

  @override
  String get onboardingScanTitle => 'اسکین کریں یا بولیں';

  @override
  String get onboardingScanBody =>
      'اسمارٹ اسکیننگ اور وائس کمانڈز کے ساتھ وقت بچائیں۔ بس اپنی رسید کی تصویر لیں یا ایپ کو بتائیں کہ آپ نے کیا خرچ کیا—یہ آپ کے لیے تفصیلات سنبھال لے گی۔';

  @override
  String get onboardingTransactionsTitle => 'اسمارٹ لنکڈ ٹرانزیکشنز';

  @override
  String get onboardingTransactionsBody =>
      'ایک حقیقی مربوط نظام کا تجربہ کریں۔ جب آپ کسی قرض کو \'وصول شدہ\' کے طور پر نشان زد کرتے ہیں، تو ایپ خود بخود اسے آمدنی کے طور پر ریکارڈ کر لیتی ہے۔ جب آپ بل ادا کرتے ہیں، تو یہ فوری طور پر خرچ کے طور پر درج ہو جاتا ہے۔';

  @override
  String get onboardingCollaborationTitle => 'ریئل ٹائم تعاون';

  @override
  String get onboardingCollaborationBody =>
      'رابطے کے لحاظ سے وصولی اور واجب الادا رقوم کو ٹریک کریں۔ پیشہ ورانہ واٹس ایپ ریمائنڈرز بھیجیں تاکہ یہ یقینی بنایا جا سکے کہ آپ کو ہمیشہ وقت پر ادائیگی ملے۔';

  @override
  String get onboardingSyncTitle => 'منظم اور ذاتی نوعیت کا';

  @override
  String get onboardingSyncBody =>
      'گھر، دکان یا دوسرے کام کے لیے علیحدہ کاروبار بنائیں۔ کسٹم وجیٹس کے ساتھ اپنے ڈیش بورڈ کو اپنی مرضی کے مطابق بنائیں، اور تمام آلات پر ڈیٹا سنک رکھیں۔';

  @override
  String get guideAccountsTitle => 'اپنے تمام اکاؤنٹس کا نظم کریں';

  @override
  String get guideAccountsBody =>
      'نقد، بینک اور بچت کے کھاتوں کو ایک جگہ ٹریک کریں۔ اپنے اثاثوں اور واجبات سے خودکار طور پر حساب کی گئی اپنی کل مالیت دیکھیں۔';

  @override
  String get guideCreditCardsTitle => 'کریڈٹ کارڈ مینجمنٹ';

  @override
  String get guideCreditCardsBody =>
      'کریڈٹ کی حدیں اور بلنگ سائیکل سیٹ کریں۔ FlowKarobar آپ کو مقررہ تاریخ سے پہلے مطلع کرے گا تاکہ آپ کی ادائیگی کبھی نہ چھوٹے-';

  @override
  String get guideBulkImportTitle => 'بلک امپورٹ ٹرانزیکشنز';

  @override
  String get guideBulkImportBody =>
      'CSV فائلوں یا اپنے کلپ بورڈ (Google Sheets) سے سینکڑوں لین دین فوری طور پر درآمد کر کے وقت بچائیں۔';

  @override
  String get guideBudgetsTitle => 'سمارٹ زمرہ بجٹ';

  @override
  String get guideBudgetsBody =>
      'کسی بھی زمرے کے لیے ماہانہ خرچ کی حدیں مقرر کریں۔ ٹریک پر رہنے اور زیادہ بچت کرنے کے لیے استعمال کے اشارے استعمال کریں۔';

  @override
  String get guideAutoSettleTitle => 'خودکار طور پر تیار کردہ لین دین';

  @override
  String get guideAutoSettleBody =>
      'وصولی کو \'وصول شدہ\' کے طور پر نشان زد کرنے سے خود بخود آمدنی کا اندراج ہو جاتا ہے۔ بل کی ادائیگی فوری طور پر خرچ کو لاگ کرتی ہے—آپ کے ریکارڈ کو مکمل طور پر منسلک رکھتی ہے۔';

  @override
  String get guideSplitSettleTitle => 'بل تقسیم کریں اور بلک سیٹل کریں';

  @override
  String get guideSplitSettleBody =>
      'متعدد رابطوں کے ساتھ اخراجات کو آسانی سے تقسیم کریں۔ ایک ہی رابطے کے ساتھ تمام بقایا واجبات کو ایک ہی نل میں صاف کرنے کے لیے بلک سیٹلمنٹ کا استعمال کریں۔';

  @override
  String get deleteTransfer => 'ٹرانسفر حذف کریں';

  @override
  String get deleteTransferConfirm =>
      'کیا آپ واقعی اس ٹرانسفر کو حذف کرنا چاہتے ہیں؟ اس سے دونوں کھاتوں کا بیلنس اپ ڈیٹ ہو جائے گا۔';

  @override
  String get deleteReceivable => 'وصولی حذف کریں';

  @override
  String get deleteReceivableConfirm =>
      'کیا آپ واقعی اس وصولی کو حذف کرنا چاہتے ہیں؟ اس عمل کو واپس نہیں لیا جا سکتا۔';

  @override
  String get deletePayable => 'واجب الادا حذف کریں';

  @override
  String get deletePayableConfirm =>
      'کیا آپ واقعی اس واجب الادا کو حذف کرنا چاہتے ہیں؟ اس عمل کو واپس نہیں لیا جا سکتا۔';

  @override
  String get transferDeleted => 'ٹرانسفر کامیابی سے حذف کر دیا گیا';

  @override
  String get transferUpdated => 'ٹرانسفر کامیابی سے اپ ڈیٹ کر دیا گیا';

  @override
  String get editTransfer => 'ٹرانسفر میں ترمیم کریں';

  @override
  String get updateTransfer => 'ٹرانسفر اپ ڈیٹ کریں';

  @override
  String get dashboardHeroCombineTitle => 'مجموعی فروخت دیکھیں';

  @override
  String get dashboardHeroCombineSubtitle =>
      'اس کاروبار کی ڈیش بورڈ فروخت میں کون سے دوسرے کاروبار شامل کرنے ہیں، منتخب کریں۔';

  @override
  String get dashboardHeroCombineNoSummary =>
      'رقم لوڈ کرنے کے لیے ایک بار کھولیں۔';

  @override
  String get dashboardHeroCombineNoOthers =>
      'شامل کرنے کے لیے کوئی دوسرا کاروبار نہیں۔';

  @override
  String get itemizedDetails => 'آئٹم وار تفصیلات';

  @override
  String get addItemizedDetails => 'آئٹم وار تفصیلات شامل کریں';

  @override
  String itemizedHeaderQuantityLabel(String quantity) {
    return '$quantity یونٹ';
  }

  @override
  String get unitPrice => 'یونٹ کی قیمت';

  @override
  String get unitsQuantity => 'یونٹ/مقدار';

  @override
  String get price => 'قیمت';

  @override
  String get itemized => 'آئٹم وار';

  @override
  String get nextGenerated => 'اگلی بار تیار کیا جائے گا';

  @override
  String get never => 'کبھی نہیں';

  @override
  String get showChart => 'چارٹ دکھائیں';

  @override
  String get showList => 'فہرست دکھائیں';

  @override
  String get budget => 'بجٹ';

  @override
  String get relatedTransactions => 'متعلقہ لین دین';

  @override
  String get advanced => 'ایڈوانس';

  @override
  String get autoSyncOnStartup => 'اسٹارٹ اپ پر آٹو سنک';

  @override
  String get autoSyncDescription => 'ایپ کھلنے پر ڈیٹا خودکار طور پر سنک کریں';

  @override
  String get premiumVerificationToken => 'پریمیم تصدیقی ٹوکن';

  @override
  String get tokenExpiry => 'ٹوکن کی میعاد';

  @override
  String get refreshToken => 'ٹوکن ری فریش کریں';

  @override
  String get tokenValid => 'پریمیم تصدیقی ٹوکن درست ہے';

  @override
  String get tokenExpiringSoon => 'جلد ختم ہونے والا ہے';

  @override
  String get tokenExpired => 'میعاد ختم ہوگئی';

  @override
  String get premiumTokenMissing => 'پریمیم ٹوکن غائب ہے';

  @override
  String get noTokenGenerated => 'ابھی تک کوئی ٹوکن نہیں بنایا گیا';

  @override
  String get tokenRegeneratedSuccess =>
      'پریمیم ٹوکن کامیابی سے دوبارہ تیار کر لیا گیا';

  @override
  String get fetchPremiumToken => 'پریمیم ٹوکن حاصل کریں';

  @override
  String get premiumTokenSyncedSuccess =>
      'پریمیم کی حیثیت کامیابی سے ہم آہنگ ہو گئی!';

  @override
  String get premiumTokenNotFound =>
      'گوگل ڈرائیو پر کوئی پریمیم تصدیق نہیں ملی۔';

  @override
  String get premiumTokenDescription =>
      'یہ ٹوکن آپ کو ونڈوز اور دیگر پلیٹ فارمز پر اپنی پریمیم خریداری استعمال کرنے کی اجازت دیتا ہے۔ پریمیم اسٹیٹس کو خود بخود ہم آہنگ کرنے کے لیے اسی گوگل اکاؤنٹ سے لاگ ان کریں۔';

  @override
  String get googleDriveNotConnected =>
      'گوگل ڈرائیو منسلک نہیں ہے۔ کلاؤڈ تصدیق دستیاب نہیں ہوگی۔';

  @override
  String get updateAvailable => 'اپ ڈیٹ دستیاب ہے';

  @override
  String updateAvailableMessage(String version) {
    return 'فلوپیسا کا ایک نیا ورژن ($version) دستیاب ہے۔ تازہ ترین خصوصیات اور بہتری حاصل کرنے کے لیے ابھی اپ ڈیٹ کریں!';
  }

  @override
  String get whatsNew => 'نیا کیا ہے:';

  @override
  String get later => 'بعد میں';

  @override
  String get updateNow => 'ابھی اپ ڈیٹ کریں';

  @override
  String get downloadingUpdate => 'اپ ڈیٹ ڈاؤن لوڈ ہو رہا ہے';

  @override
  String downloadingPercentage(String percentage) {
    return 'ڈاؤن لوڈ ہو رہا ہے: $percentage%';
  }

  @override
  String get downloadingProgress => 'ڈاؤن لوڈ ہو رہا ہے...';

  @override
  String get doNotCloseApp =>
      'براہ کرم ایپلیکیشن بند نہ کریں۔ ختم ہونے کے بعد، انسٹالر خود بخود لانچ ہو جائے گا۔';

  @override
  String get updateFailed => 'اپ ڈیٹ ناکام ہو گیا';

  @override
  String updateFailedMessage(String error) {
    return 'اپ ڈیٹ ڈاؤن لوڈ کرنے کے دوران ایک خرابی پیش آئی:\n\n$error\n\nبراہ کرم اپنا انٹرنیٹ کنکشن چیک کریں اور دوبارہ کوشش کریں۔';
  }

  @override
  String get accountStatement => 'اکاؤنٹ اسٹیٹمنٹ';

  @override
  String get startingBalance => 'ابتدائی بیلنس';

  @override
  String get endingBalance => 'آخری بیلنس';

  @override
  String get totalCredits => 'کل کریڈٹ';

  @override
  String get totalDebits => 'کل ڈیبٹ';

  @override
  String get statementPeriod => 'اسٹیٹمنٹ کی مدت';

  @override
  String get noStatementEntries =>
      'اس مدت کے لیے کوئی لین دین یا ٹرانسفر نہیں ملا۔';

  @override
  String get credit => 'کریڈٹ';

  @override
  String get debit => 'ڈیبٹ';

  @override
  String get runningBalance => 'بیلنس';

  @override
  String get attachments => 'منسلکات';

  @override
  String get addAttachment => 'منسلکات شامل کریں';

  @override
  String get noAttachments => 'ابھی تک کوئی منسلک فائل نہیں ہے';

  @override
  String get documents => 'دستاویزات';

  @override
  String get storage => 'اسٹوریج';

  @override
  String get storageUsed => 'استعمال شدہ اسٹوریج';

  @override
  String get documentBackup => 'دستاویزات کا بیک اپ';

  @override
  String get exportBackup => 'ایکسپورٹ';

  @override
  String get importBackup => 'امپورٹ';

  @override
  String get backupExported => 'بیک اپ کامیابی سے ایکسپورٹ ہو گیا';

  @override
  String get backupImported => 'بیک اپ کامیابی سے امپورٹ ہو گیا';

  @override
  String get uploadingToCloud => 'کلاؤڈ پر اپ لوڈ ہو رہا ہے...';

  @override
  String get downloadingFromCloud => 'کلاؤڈ سے ڈاؤن لوڈ ہو رہا ہے...';

  @override
  String get importingBackup => 'بیک اپ امپورٹ کیا جا رہا ہے...';

  @override
  String uploadingPercentage(String percentage) {
    return 'اپ لوڈ ہو رہا ہے: $percentage%';
  }

  @override
  String get exportOptions => 'ایکسپورٹ کے اختیارات';

  @override
  String get importOptions => 'امپورٹ کے اختیارات';

  @override
  String get localDevice => 'مقامی ڈیوائس';

  @override
  String get googleDriveCloud => 'گوگل ڈرائیو (کلاؤڈ)';

  @override
  String get selectExportDestination =>
      'منتخب کریں کہ آپ اپنی دستاویزات کہاں ایکسپورٹ کرنا چاہتے ہیں';

  @override
  String get selectImportSource =>
      'منتخب کریں کہ آپ اپنی دستاویزات کہاں سے امپورٹ کرنا چاہتے ہیں';

  @override
  String get noCloudBackupFound => 'کوئی کلاؤڈ بیک اپ نہیں ملا';

  @override
  String get checkingCloudBackup => 'کلاؤڈ بیک اپ کی جانچ کی جا رہی ہے...';

  @override
  String get createCloudBackup => 'کلاؤڈ بیک اپ بنائیں';

  @override
  String get updateCloudBackup => 'کلاؤڈ بیک اپ اپ ڈیٹ کریں';

  @override
  String lastBackedUp(String time) {
    return 'آخری بیک اپ $time';
  }

  @override
  String get relativeJustNow => 'ابھی ابھی';

  @override
  String relativeMinutesAgo(String minutes) {
    return '$minutes منٹ پہلے';
  }

  @override
  String relativeHoursAgo(String hours) {
    return '$hours گھنٹے پہلے';
  }

  @override
  String relativeDaysAgo(String days) {
    return '$days دن پہلے';
  }

  @override
  String get documentsAndStorage => 'دستاویزات اور اسٹوریج';

  @override
  String get viewAllDocuments => 'تمام دستاویزات دیکھیں';

  @override
  String get deleteAttachmentConfirm =>
      'کیا آپ واقعی اس منسلک فائل کو حذف کرنا چاہتے ہیں؟';

  @override
  String get deleteAttachmentEditWarning =>
      'یہ منسلک فائل صرف تب ہی مستقل طور پر حذف ہوگی جب آپ لین دین کو محفوظ کریں گے۔';

  @override
  String get chooseDocument => 'دستاویزات منتخب کریں';

  @override
  String get cameraSubtitle => 'اپنی رسید یا دستاویز کی تصویر لیں';

  @override
  String get gallerySubtitle => 'اپنی گیلری سے تصاویر منتخب کریں';

  @override
  String get chooseDocumentSubtitle =>
      'پی ڈی ایف یا دیگر دستاویزات کی فائلیں منتخب کریں';

  @override
  String get exportAsPdf => 'پی ڈی ایف کے طور پر برآمد کریں';

  @override
  String get exportAsPdfSubtitle =>
      'لین دین کی تفصیلات اور منسلکات کے ساتھ پی ڈی ایف بنائیں';

  @override
  String get exportPdfWithAttachments => 'منسلکات کے ساتھ پی ڈی ایف';

  @override
  String get exportPdfWithAttachmentsSubtitle =>
      'پریمیم • منسلکہ تصاویر/پی ڈی ایف کے ساتھ خوبصورت رپورٹ';

  @override
  String get generatingPdfReport => 'پی ڈی ایف رپورٹ تیار کی جا رہی ہے...';

  @override
  String get generatingPdfReportSubtitle =>
      'براہ کرم انتظار کریں جب تک ہم آپ کے لین دین اور منسلکات کو مرتب کرتے ہیں';

  @override
  String get transactionsAttachmentReport => 'لین دین منسلکہ رپورٹ';

  @override
  String generatedOn(Object date) {
    return '$date کو تیار کیا گیا';
  }

  @override
  String pageOf(Object current, Object total) {
    return 'صفحہ $current کا $total';
  }

  @override
  String get pdfAppendedMessage =>
      'پی ڈی ایف دستاویز (اس کارڈ کے بعد منسلک ہے)';

  @override
  String get imageAppendedMessage => 'تصویری منسلکہ (اگلے صفحے پر منسلک ہے)';

  @override
  String get attachmentFile => 'منسلکہ فائل';

  @override
  String get noTransactionsWithAttachments =>
      'منسلکات کے ساتھ کوئی لین دین نہیں ملا۔';

  @override
  String get documentSyncRequired => 'دستاویزات کا بیک اپ ضروری ہے';

  @override
  String get documentSyncRequiredSubtitle =>
      'آپ کے پاس نئے منسلکات ہیں۔ بیک اپ کے لیے ٹیپ کریں۔';

  @override
  String get textSize => 'ٹیکسٹ کا سائز';

  @override
  String get textSizeSubtitle => 'پوری ایپلیکیشن میں ٹیکسٹ کا سائز تبدیل کریں';

  @override
  String get horizontalSpacing => 'افقی فاصلہ';

  @override
  String get horizontalSpacingSubtitle =>
      'ٹیکسٹ کے حروف کے درمیان افقی فاصلہ تبدیل کریں';

  @override
  String get verticalSpacing => 'عمودی فاصلہ';

  @override
  String get verticalSpacingSubtitle =>
      'ٹیکسٹ کی لائنوں کے درمیان عمودی فاصلہ تبدیل کریں';

  @override
  String get largeLabel => 'بڑا';

  @override
  String get smallLabel => 'چھوٹا';

  @override
  String get tightLabel => 'تنگ';

  @override
  String get wideLabel => 'کشادہ';

  @override
  String get condensedLabel => 'گنجان';

  @override
  String get looseLabel => 'کھلا';

  @override
  String get doubleLabel => 'دوگنا';

  @override
  String get tripleLabel => 'تگنا';

  @override
  String get tags => 'ٹیگز';

  @override
  String get transactionTags => 'لین دین کے ٹیگز';

  @override
  String get suggestedTags => 'تجویز کردہ ٹیگز';

  @override
  String get addTagHint => 'ٹیگ شامل کریں...';

  @override
  String get noTagsUsedYet => 'ابھی تک کوئی ٹیگ استعمال نہیں ہوا۔';

  @override
  String get filterWithoutTags => 'بغیر ٹیگ';

  @override
  String get deleteTagTitle => 'ٹیگ حذف کریں';

  @override
  String deleteTagConfirm(String tagName) {
    return 'کیا آپ واقعی ٹیگ \"$tagName\" کو مستقل طور پر حذف کرنا چاہتے ہیں؟ یہ کسی بھی لین دین میں استعمال نہیں ہو رہا ہے۔';
  }

  @override
  String get cannotDeleteTagTitle => 'ٹیگ حذف نہیں کیا جا سکتا';

  @override
  String cannotDeleteTagMessage(int count) {
    return 'یہ ٹیگ فی الحال $count لین دین میں استعمال ہو رہا ہے۔ حذف کرنے سے پہلے آپ کو ان لین دین سے اسے ہٹانا ہوگا۔';
  }

  @override
  String get tagDeletedSuccessfully => 'ٹیگ کامیابی کے ساتھ حذف ہو گیا';

  @override
  String get removeTagConfirm =>
      'کیا آپ واقعی اس لین دین سے اس ٹیگ کو ہٹانا چاہتے ہیں؟';

  @override
  String failedToUpdateTags(String error) {
    return 'ٹیگز اپ ڈیٹ کرنے میں ناکام: $error';
  }

  @override
  String get unusedTagIndicator => 'غیر استعمال شدہ';

  @override
  String createTagQuery(String tagName) {
    return 'ٹیگ \"$tagName\" بنائیں';
  }

  @override
  String get renameTagTitle => 'ٹیگ کا نام تبدیل کریں';

  @override
  String get tagNameLabel => 'ٹیگ کا نام';

  @override
  String get tagOptions => 'ٹیگ کے اختیارات';

  @override
  String get longPressTagHint =>
      'نام تبدیل کرنے یا حذف کرنے کے لیے کسی بھی ٹیگ پر دیر تک دبائیں';

  @override
  String get tagRenamedSuccessfully =>
      'ٹیگ کا نام کامیابی کے ساتھ تبدیل ہو گیا';

  @override
  String get todaySales => 'آج کی فروخت';

  @override
  String get lowStockAlert => 'کم اسٹاک الرٹ';

  @override
  String get todayPurchases => 'آج کی خریداری';

  @override
  String get openToDeliver => 'ڈیلیور کرنا باقی';

  @override
  String get openToReceive => 'وصول کرنا باقی';

  @override
  String get expiringLots => 'ختم ہونے والے لاٹس';

  @override
  String get stockValue => 'اسٹاک ویلیو';

  @override
  String get recentOrders => 'حالیہ آرڈرز';

  @override
  String ordersCountLabel(int count) {
    return '$count آرڈرز';
  }

  @override
  String itemsCountLabel(int count) {
    return '$count آئٹمز';
  }

  @override
  String get salesSummary => 'فروخت کا خلاصہ';

  @override
  String get purchasesSummary => 'خریداری کا خلاصہ';

  @override
  String get stockSummary => 'اسٹاک کا خلاصہ';

  @override
  String get last7DaysTrend => 'پچھلے 7 دن';

  @override
  String get avgOrderValue => 'اوسط آرڈر';

  @override
  String get healthyStock => 'صحت مند مصنوعات';

  @override
  String get outOfStock => 'اسٹاک ختم';

  @override
  String get totalProducts => 'کل مصنوعات';

  @override
  String get lowStockProducts => 'کم اسٹاک مصنوعات';

  @override
  String get outOfStockProducts => 'ختم اسٹاک مصنوعات';

  @override
  String get damagedStock => 'خراب اسٹاک';

  @override
  String get productStockHealth => 'مصنوعات اسٹاک کی صحت';

  @override
  String get periodFilter => 'مدت فلٹر';

  @override
  String get totalSales => 'کل فروخت';

  @override
  String get totalPurchases => 'کل خریداری';

  @override
  String get salesTrend => 'فروخت کا رجحان';

  @override
  String get purchasesTrend => 'خریداری کا رجحان';

  @override
  String get dayTotal => 'دن کا کل';

  @override
  String get runningTotal => 'مجموعی کل';

  @override
  String get noOrdersFound => 'کوئی آرڈر نہیں ملا';

  @override
  String get aging => 'واجب الادا عمر';

  @override
  String get agingCurrent => 'موجودہ';

  @override
  String get aging1to30 => '1–30 دن';

  @override
  String get aging31to60 => '31–60 دن';

  @override
  String get aging61to90 => '61–90 دن';

  @override
  String get aging90Plus => '90+ دن';

  @override
  String get receivableAging => 'وصولی کی عمر';

  @override
  String get payableAging => 'ادائیگی کی عمر';

  @override
  String get openOrders => 'کھلے آرڈرز';

  @override
  String get viewAllOrders => 'سب دیکھیں';

  @override
  String get settlementProgress => 'تصفیہ کی پیش رفت';

  @override
  String get appearanceCustomization => 'ظاہری شکل';

  @override
  String get appearanceCustomizationSubtitle => 'پیسے، سطح، ماڈیولز اور تھیم';

  @override
  String get appearanceCustomizationDesc =>
      'پیسے کے رنگ، سطح، مرکزی ٹیبز اور فیچر ماڈیولز کے رنگ، اور Advanced ColorScheme رولز حسبِ ضرورت بنائیں۔ لائٹ اور ڈارک موڈ مختلف رنگ استعمال کر سکتے ہیں۔ ماڈیول رنگ آپ کے کاروبار کے ایکسینٹ سے آزاد ہیں — ایکسینٹ لائیو پیش منظر ہیڈر سے تبدیل کریں۔ تبدیلیاں فوراً لاگو ہوتی ہیں۔';

  @override
  String get appearanceCashbookColor => 'کاروبار ایکسینٹ';

  @override
  String get appearanceCashbookColorDesc =>
      'اس کاروبار کے لیے ہیڈر گریڈینٹ اور تھیم پرائمری۔ لائٹ اور ڈارک دونوں کے لیے ایک رنگ۔';

  @override
  String get appearanceCashbookColorFromTheme => 'موجودہ تھیم سے';

  @override
  String get appearanceBackground => 'پس منظر';

  @override
  String get appearanceCard => 'کارڈ';

  @override
  String get appearanceText => 'متن';

  @override
  String get appearanceTextSecondary => 'ثانوی متن';

  @override
  String get appearancePreviewTitle => 'لائیو پیش منظر';

  @override
  String get appearanceAccent => 'ایکسینٹ';

  @override
  String get appearanceModules => 'ماڈیولز';

  @override
  String get appearanceModulesDesc => 'باٹم ٹاسک بار اور ماڈیول کروم رنگ';

  @override
  String get appearanceModulesShell => 'مرکزی ٹیبز';

  @override
  String get appearanceModulesFeatures => 'فیچرز';

  @override
  String get appearanceAdvanced => 'ایڈوانسڈ';

  @override
  String get appearanceAdvancedDesc =>
      'Material ColorScheme رولز (primary، secondary، سطحیں، آؤٹ لائنز، اور on-رنگ)';

  @override
  String get appearanceSchemePrimary => 'Primary';

  @override
  String get appearanceSchemeOnPrimary => 'On primary';

  @override
  String get appearanceSchemePrimaryContainer => 'Primary container';

  @override
  String get appearanceSchemeOnPrimaryContainer => 'On primary container';

  @override
  String get appearanceSchemeSecondary => 'Secondary';

  @override
  String get appearanceSchemeOnSecondary => 'On secondary';

  @override
  String get appearanceSchemeSecondaryContainer => 'Secondary container';

  @override
  String get appearanceSchemeOnSecondaryContainer => 'On secondary container';

  @override
  String get appearanceSchemeSurface => 'سطح (Surface)';

  @override
  String get appearanceSchemeOnSurface => 'سطح پر رنگ (On surface)';

  @override
  String get appearanceSchemeSurfaceContainerHighest =>
      'سطح کنٹینر – سب سے اونچا (Surface container highest)';

  @override
  String get appearanceSchemeOnSurfaceVariant =>
      'سطح ویریئنٹ پر رنگ (On surface variant)';

  @override
  String get appearanceSchemeOutline => 'آؤٹ لائن (Outline)';

  @override
  String get appearanceSchemeOutlineVariant =>
      'آؤٹ لائن ویریئنٹ (Outline variant)';

  @override
  String get appearancePresets => 'پری سیٹس';

  @override
  String get appearancePresetsDesc =>
      'اس ڈیوائس پر مشترکہ — کسی بھی کاروبار پر وہی شکل لگائیں';

  @override
  String get appearanceSavePreset => 'پری سیٹ کے طور پر محفوظ کریں';

  @override
  String get appearanceSavePresetTitle => 'ظاہری شکل پری سیٹ محفوظ کریں';

  @override
  String get appearanceSavePresetHint => 'پری سیٹ کا نام';

  @override
  String get appearancePresetSaved => 'پری سیٹ محفوظ ہو گیا';

  @override
  String get appearancePresetApplied => 'پری سیٹ لاگو ہو گیا';

  @override
  String get appearancePresetDeleted => 'پری سیٹ حذف ہو گیا';

  @override
  String get appearancePresetUpdated => 'پری سیٹ اپ ڈیٹ ہو گیا';

  @override
  String get appearancePresetUpdate => 'پری سیٹ اپ ڈیٹ کریں';

  @override
  String appearancePresetUpdateConfirm(String name) {
    return '\"$name\" کو اپنی موجودہ ظاہری شکل اور کاروبار ایکسینٹ سے بدل دیں؟';
  }

  @override
  String get appearancePresetDelete => 'پری سیٹ حذف کریں';

  @override
  String appearancePresetDeleteConfirm(String name) {
    return 'پری سیٹ \"$name\" حذف کریں؟ یہ واپس نہیں ہو سکتا۔';
  }

  @override
  String get appearancePresetNameRequired => 'اس پری سیٹ کا نام درج کریں';

  @override
  String get appearancePresetBuiltIn => 'بلٹ اِن';

  @override
  String get appearancePresetDefault => 'ڈیفالٹ';

  @override
  String get appearancePresetOceanMist => 'اوشن مسٹ';

  @override
  String get appearancePresetMidnightGraphite => 'مڈنائٹ گریفائٹ';

  @override
  String get appearancePresetForestLedger => 'فارسٹ لیجر';

  @override
  String get appearancePresetRoseGold => 'روز گولڈ';

  @override
  String get appearancePresetArcticMinimal => 'آرکٹک منیمل';

  @override
  String get appearancePresetObsidianGray => 'آبسیڈین گرے';

  @override
  String get appearanceResetMode => 'اس موڈ کو ری سیٹ کریں';

  @override
  String get appearanceResetAll => 'تمام رنگ ری سیٹ کریں';

  @override
  String get appearancePickLightSafe => 'لائٹ پس منظر پر پڑھنے کے قابل رنگ';

  @override
  String get appearancePickDarkSafe => 'ڈارک پس منظر پر پڑھنے کے قابل رنگ';

  @override
  String get appearancePickHue => 'رنگ';

  @override
  String get appearancePickShade => 'شیڈ';

  @override
  String get appearancePickShadeHint =>
      'ربن پر قریبی رنگ بھی شامل (پچھلا اور اگلا)';

  @override
  String get categoryStockOverall => 'مجموعی';

  @override
  String get categoryCurrentOnHand => 'موجودہ اسٹاک';

  @override
  String get categoryPeriodPerformance => 'مدت کی کارکردگی';

  @override
  String get categoryRevenue => 'آمدنی';

  @override
  String get categoryCogs => 'مال کی لاگت';

  @override
  String get categoryGrossProfit => 'مجموعی منافع';

  @override
  String get categoryQtyIn => 'آمد';

  @override
  String get categoryQtyOut => 'روانہ';

  @override
  String categoryProductCount(int count) {
    return '$count مصنوعات';
  }

  @override
  String categoryTransactionCount(int count) {
    return '$count لین دین';
  }

  @override
  String get categoryDamagedGoods => 'خراب مال';

  @override
  String get categoryOrderExpenses => 'آرڈر اخراجات';

  @override
  String categoryLowStockCount(int count) {
    return '$count کم اسٹاک';
  }

  @override
  String categoryOutOfStockCount(int count) {
    return '$count اسٹاک ختم';
  }

  @override
  String get noCategoriesYet => 'ابھی کوئی زمرہ نہیں';

  @override
  String get categoryCannotDeleteSystem =>
      'یہ زمرہ خودکار نقد اندراجات کے لیے استعمال ہوتا ہے اور حذف نہیں ہو سکتا۔';

  @override
  String get categoryCannotDeleteInUse =>
      'حذف کرنے سے پہلے اس زمرے کی مصنوعات منتقل یا بغیر زمرہ کریں۔';

  @override
  String get categoryGrossLoss => 'مجموعی نقصان';

  @override
  String get txRelatedDamagedLot => 'خراب لاٹ';

  @override
  String get txRelatedLot => 'لاٹ';

  @override
  String get txRelatedOnHand => 'موجود';

  @override
  String get txRelatedSourcePurchase => 'ماخذ خریداری';

  @override
  String get txRelatedCollection => 'وصولی';

  @override
  String get txRelatedPayment => 'ادائیگی';

  @override
  String get txRelatedCustomerRefund => 'گاہک ریفنڈ';

  @override
  String get txRelatedSupplierRefund => 'سپلائر ریفنڈ';

  @override
  String get txRelatedOrderCost => 'آرڈر لاگت';

  @override
  String get salesAndPurchases => 'فروخت اور خریداری';

  @override
  String get tradeAging => 'تجارتی ایجنگ';

  @override
  String get noSalesOrPurchases => 'اس مدت میں کوئی فروخت یا خریداری نہیں';

  @override
  String get noGrossProfitPeriod => 'اس مدت کے لیے مجموعی منافع کا ڈیٹا نہیں';

  @override
  String get periodRevenue => 'آمدنی';

  @override
  String get periodCogs => 'اشیا کی لاگت';

  @override
  String get collectionRate => 'وصولی';

  @override
  String get paymentRate => 'ادائیگی';

  @override
  String get grossProfitTrend => 'آمدنی بنام لاگت رجحان';

  @override
  String get pinnedItems => 'پن کیے گئے آئٹمز';

  @override
  String get dashboardPresets => 'پری سیٹس';

  @override
  String get dashboardSavePreset => 'محفوظ کریں';

  @override
  String get dashboardSavePresetTitle => 'پری سیٹ محفوظ کریں';

  @override
  String get dashboardSavePresetHint => 'پری سیٹ کا نام';

  @override
  String get dashboardPresetSaved => 'پری سیٹ محفوظ ہو گیا';

  @override
  String get dashboardPresetApplied => 'پری سیٹ لاگو ہو گیا';

  @override
  String get dashboardPresetHidden => 'پری سیٹ فہرست سے ہٹا دیا گیا';

  @override
  String get dashboardPresetRemoveFromList => 'فہرست سے ہٹائیں';

  @override
  String get dashboardPresetSales => 'فروخت';

  @override
  String get dashboardPresetPurchases => 'خریداریاں';

  @override
  String get dashboardPresetStock => 'اسٹاک';

  @override
  String get dashboardPresetCredits => 'کریڈٹ';

  @override
  String get dashboardPresetAssets => 'اثاثے';

  @override
  String get dashboardPresetProfit => 'منافع';

  @override
  String get dashboardPresetCurrent => 'موجودہ';

  @override
  String get pnlCollections => 'وصولی بمقابلہ واجب الادا';

  @override
  String get profitTrend => 'منافع کا رجحان';

  @override
  String get pnlDeliveryHint => 'ترسیل پر تسلیم شدہ';

  @override
  String get pnlCollectionsHint => 'مدت کی فروخت پر وصولی اور واجب الادا';

  @override
  String get periodCollected => 'وصول شدہ';

  @override
  String get periodStillDue => 'ابھی واجب';

  @override
  String get last12MonthsTrend => 'پچھلے 12 مہینے';

  @override
  String get dashboardHiddenPresets => 'چھپے ہوئے پری سیٹس';

  @override
  String get dashboardShowPreset => 'دکھائیں';

  @override
  String get dashboardPresetDeleted => 'پری سیٹ حذف ہو گیا';

  @override
  String get dashboardPresetDelete => 'پری سیٹ حذف کریں';

  @override
  String dashboardPresetDeleteConfirm(String name) {
    return 'پری سیٹ \"$name\" حذف کریں؟ اسے واپس نہیں کیا جا سکتا۔';
  }

  @override
  String get dashboardPinnedItemsEmpty =>
      'یہاں دکھانے کے لیے ان کی تفصیل والی اسکرین سے آئٹمز پن کریں';

  @override
  String get dashboardPinnedItemsExpand => 'پن کیے گئے آئٹمز دکھائیں';

  @override
  String get dashboardPinnedItemsCollapse => 'پن کیے گئے آئٹمز چھپائیں';

  @override
  String get dashboardKeepOnePreset => 'ڈیش بورڈ پر کم از کم ایک پری سیٹ رکھیں';

  @override
  String get dashboardRenamePresetTitle => 'پری سیٹ کا نام تبدیل کریں';

  @override
  String get dashboardPresetRenamed => 'پری سیٹ کا نام تبدیل ہو گیا';
}
