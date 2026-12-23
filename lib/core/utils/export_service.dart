import 'package:flowpaisa/core/utils/tabular_parser.dart';
import 'package:flowpaisa/features/accounts/domain/models/account_models.dart';
import 'package:flowpaisa/features/accounts/data/accounts_repository.dart';
import 'package:flowpaisa/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flowpaisa/core/utils/native_share.dart';
import 'package:path/path.dart' as p;
import 'package:flowpaisa/core/utils/icon_helper.dart';
import 'package:flowpaisa/features/transactions/data/transactions_repository.dart';
import 'package:flowpaisa/features/transactions/domain/models.dart';
import 'package:flowpaisa/features/payables/data/payables_repository.dart';
import 'package:flowpaisa/features/receivables/data/receivables_repository.dart';
import 'package:flowpaisa/features/analytics/data/analytics_repository.dart';
import 'package:flowpaisa/features/orders/domain/order_aging.dart';
import 'package:flowpaisa/core/database/database.dart';
import 'package:flowpaisa/core/theme/app_colors.dart';
import 'package:flowpaisa/core/utils/date_formatter.dart';
import 'package:flowpaisa/core/utils/amount_formatter.dart';
import 'package:flowpaisa/features/catalog/domain/catalog_discounts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:intl/intl.dart';
import 'package:arabic_reshaper/arabic_reshaper.dart';

class ExportService {
  final TransactionsRepository _transactionsRepository;
  final AppDatabase _database;
  final String _dateFormat;
  final Map<String, String> _customFonts;

  static pw.Font? _cachedFont;
  static pw.Font? _unicodeFont;
  static pw.Font? _unicodeFontBold;
  final _reshaper = ArabicReshaper();

  // Maps language code to loaded font instance
  final Map<String, pw.Font?> _loadedFonts = {};
  final Map<String, pw.Font?> _loadedBoldFonts = {};

  pw.Font? get _instHindiFont => _loadedFonts['hi'];
  pw.Font? get _instHindiFontBold => _loadedBoldFonts['hi'];
  pw.Font? get _instEnglishFont => _loadedFonts['en'];
  pw.Font? get _instEnglishFontBold => _loadedBoldFonts['en'];

  ExportService(this._transactionsRepository, this._database,
      {String? dateFormat, Map<dynamic, dynamic>? customFonts})
      : _dateFormat = dateFormat ?? AppDateFormatter.defaultPattern,
        _customFonts = customFonts != null
            ? Map<String, String>.from(customFonts)
            : const {};

  /// App mark used on every PDF report watermark / footer.
  static const String appReportLogoAsset = 'assets/images/logo_square.svg';

  /// Brand blue for watermark / footer logo tint (#006699).
  static const PdfColor appReportBrandBlue =
      PdfColor(0 / 255.0, 102 / 255.0, 153 / 255.0);

  /// Loads the shared app SVG logo for report chrome. Prefer this over ad-hoc
  /// `rootBundle` loads in new PDF exporters.
  static Future<String?> loadAppReportLogoSvg() async {
    try {
      return await rootBundle.loadString(appReportLogoAsset);
    } catch (e) {
      if (kDebugMode) {
        print('ExportService: Failed to load app report logo SVG: $e');
      }
      return null;
    }
  }

  /// Centered low-opacity app logo watermark (full page).
  static pw.Widget buildAppReportWatermark(String logoSvg) {
    return pw.FullPage(
      ignoreMargins: true,
      child: pw.Center(
        child: pw.Opacity(
          opacity: 0.03,
          child: pw.Container(
            width: 250,
            height: 250,
            child: pw.SvgImage(
              svg: logoSvg,
              colorFilter: appReportBrandBlue,
            ),
          ),
        ),
      ),
    );
  }

  /// Standard report footer: app logo + [l10n.appTitle] + page numbers.
  /// Optional [center] sits between brand and page numbers (e.g. attachment meta).
  static pw.Widget buildAppReportFooter(
    pw.Context context, {
    AppLocalizations? l10n,
    String? logoSvg,
    pw.Widget? center,
  }) {
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);
    final pageText = l10n != null
        ? l10n.pageOf(
            context.pageNumber.toString(),
            context.pagesCount.toString(),
          )
        : 'Page ${context.pageNumber} / ${context.pagesCount}';
    final appTitle = l10n?.appTitle ?? 'FlowKarobar';

    final brand = pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        if (logoSvg != null) ...[
          pw.Container(
            width: 12,
            height: 12,
            child: pw.SvgImage(
              svg: logoSvg,
              colorFilter: appReportBrandBlue,
            ),
          ),
          pw.SizedBox(width: 4),
        ],
        pw.Text(
          appTitle,
          style: pw.TextStyle(
            color: PdfColors.grey600,
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );

    final pages = pw.Text(
      pageText,
      style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 8),
    );

    final children = <pw.Widget>[
      if (isRtl) pages else brand,
      if (center != null) center,
      if (isRtl) brand else pages,
    ];

    return pw.Container(
      alignment: pw.Alignment.center,
      margin: const pw.EdgeInsets.only(top: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      padding: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: children,
      ),
    );
  }

  /// Page theme with required app watermark. Pass into [pw.MultiPage]/[pw.Page].
  static pw.PageTheme buildAppReportPageTheme({
    pw.ThemeData? theme,
    String? logoSvg,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
    pw.EdgeInsets margin = const pw.EdgeInsets.all(40),
    pw.TextDirection? textDirection,
  }) {
    return pw.PageTheme(
      pageFormat: pageFormat,
      margin: margin,
      theme: theme,
      textDirection: textDirection,
      buildBackground: logoSvg != null
          ? (pw.Context context) => buildAppReportWatermark(logoSvg)
          : null,
    );
  }

  // Helper to translate category names
  String _getLocalizedCategoryName(String? name, AppLocalizations? l10n) {
    if (name == null || l10n == null) return name ?? '-';

    switch (name.toLowerCase()) {
      case 'food':
        return l10n.categoryFood;
      case 'transport':
        return l10n.categoryTransport;
      case 'shopping':
        return l10n.categoryShopping;
      case 'bills':
        return l10n.categoryBills;
      case 'entertainment':
        return l10n.categoryEntertainment;
      case 'health':
        return l10n.categoryHealth;
      case 'salary':
        return l10n.categorySalary;
      case 'business':
        return l10n.categoryBusiness;
      case 'investment':
        return l10n.categoryInvestment;
      case 'rent':
        return l10n.categoryRent;
      case 'education':
        return l10n.categoryEducation;
      case 'gift':
        return l10n.categoryGift;
      case 'other':
        return l10n.categoryOther;
      default:
        return name;
    }
  }

  // Helper to translate transaction type abbreviations
  String _getLocalizedType(String type, AppLocalizations? l10n) {
    if (l10n == null) {
      if (type == 'INCOME') return 'Income';
      if (type == 'EXPENSE') return 'Expense';
      return type;
    }
    if (type == 'INCOME') return l10n.income;
    if (type == 'EXPENSE') return l10n.expense;
    if (type == 'P') return l10n.payableTag;
    if (type == 'R') return l10n.receivableTag;
    return type;
  }

  // Helper to translate statuses
  String _getLocalizedStatus(String status, AppLocalizations? l10n) {
    if (l10n == null) return status;
    switch (status.toUpperCase()) {
      case 'PENDING':
        return l10n.statusPending;
      case 'COMPLETED':
        return l10n.statusCompleted;
      case 'CANCELLED':
        return l10n.statusCancelled;
      case 'PAID':
        return l10n.statusPaid;
      case 'RECEIVED':
        return l10n.statusReceived;
      case 'SETTLED':
        return l10n.statusSettled;
      case 'OVERDUE':
        return l10n.statusOverdue;
      default:
        return status;
    }
  }

  /// Payment status label for export (Receivable/Payable/Paid/Received).
  /// When l10n is null, returns English fallbacks.
  String _getPaymentStatusLabel(
      {Payable? linkedPayable,
      Receivable? linkedReceivable,
      AppLocalizations? l10n}) {
    if (linkedPayable != null) {
      return linkedPayable.status == 'PAID'
          ? (l10n?.paidPayable ?? 'Paid')
          : (l10n?.pendingPayable ?? 'Payable (Pending)');
    }
    if (linkedReceivable != null) {
      return linkedReceivable.status == 'RECEIVED'
          ? (l10n?.receivedPayment ?? 'Received')
          : (l10n?.pendingReceivable ?? 'Receivable (Pending)');
    }
    return '—';
  }

  // Helper to translate months
  String _getLocalizedMonth(DateTime date, AppLocalizations? l10n) {
    if (l10n == null) return DateFormat('MMM yyyy').format(date);
    // Use the built-in DateFormat which respects the current locale
    return DateFormat.yMMM(l10n.localeName).format(date);
  }

  String _agingBucketLabel(AgingBucket bucket, AppLocalizations? l10n) {
    switch (bucket) {
      case AgingBucket.current:
        return l10n?.agingCurrent ?? 'Current';
      case AgingBucket.d1to30:
        return l10n?.aging1to30 ?? '1–30 days';
      case AgingBucket.d31to60:
        return l10n?.aging31to60 ?? '31–60 days';
      case AgingBucket.d61to90:
        return l10n?.aging61to90 ?? '61–90 days';
      case AgingBucket.d90plus:
        return l10n?.aging90Plus ?? '90+ days';
    }
  }

  pw.Widget _analyticsPdfAmountCell(String text, {PdfColor? color, AppLocalizations? l10n}) {
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: _buildText(
        text,
        style: pw.TextStyle(fontSize: 9, color: color ?? PdfColors.black),
        align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
      ),
    );
  }

  // Get AnalyticsRepository instance
  AnalyticsRepository get _analyticsRepository =>
      AnalyticsRepository(_database);

  // Load Material Icons font for PDF generation
  // Using PdfGoogleFonts.materialIcons() to get the exact font Google expects for Material Icons codePoints
  Future<pw.Font?> loadMaterialIconsFont() async {
    if (_cachedFont != null) return _cachedFont;
    try {
      final data =
          await rootBundle.load('assets/fonts/MaterialSymbolsOutlined.ttf');
      _cachedFont = pw.Font.ttf(data);
      // _cachedFont = await PdfGoogleFonts.materialIcons();
      return _cachedFont;
    } catch (e) {
      // Return null if font file is not found
      // This allows graceful fallback to colored circles
      return null;
    }
  }

  // Load Unicode font for Hindi and Urdu support
  // ALWAYS fallback to Amiri for Urdu (RTL) as requested, completely ignoring custom RTL fonts in PDF
  Future<pw.Font?> loadUnicodeFont() async {
    if (_unicodeFont != null) return _unicodeFont;
    try {
      _unicodeFont = await PdfGoogleFonts.amiriRegular();
      try {
        _unicodeFontBold = await PdfGoogleFonts.amiriBold();
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error loading Arabic bold font: $e');
        }
        _unicodeFontBold = _unicodeFont;
      }
      return _unicodeFont;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error loading Arabic font: $e');
      }
      return null;
    }
  }

  // Helper method to resolve Google Font names dynamically to static PdfGoogleFonts getters
  Future<pw.Font> _getGoogleFont(String fontName, {bool isBold = false}) async {
    switch (fontName) {
      // English Fonts
      case 'Inter':
        return isBold
            ? await PdfGoogleFonts.interBold()
            : await PdfGoogleFonts.interRegular();
      case 'Montserrat':
        return isBold
            ? await PdfGoogleFonts.montserratBold()
            : await PdfGoogleFonts.montserratRegular();
      case 'Saira':
        return isBold
            ? await PdfGoogleFonts.sairaBold()
            : await PdfGoogleFonts.sairaRegular();
      case 'Julius Sans One':
        return await PdfGoogleFonts.juliusSansOneRegular();
      case 'Space Grotesk':
        return isBold
            ? await PdfGoogleFonts.spaceGroteskBold()
            : await PdfGoogleFonts.spaceGroteskRegular();
      case 'Josefin Sans':
        return isBold
            ? await PdfGoogleFonts.josefinSansBold()
            : await PdfGoogleFonts.josefinSansRegular();
      case 'Grechen Fuemen':
        return await PdfGoogleFonts.grechenFuemenRegular();
      case 'Nothing You Could Do':
        return await PdfGoogleFonts.nothingYouCouldDoRegular();
      case 'Russo One':
        return await PdfGoogleFonts.russoOneRegular();
      case 'Alata':
        return await PdfGoogleFonts.alataRegular();
      case 'Oxanium':
        return isBold
            ? await PdfGoogleFonts.oxaniumBold()
            : await PdfGoogleFonts.oxaniumRegular();
      case 'Audiowide':
        return await PdfGoogleFonts.audiowideRegular();
      case 'Courgette':
        return await PdfGoogleFonts.courgetteRegular();
      case 'Kaushan Script':
        return await PdfGoogleFonts.kaushanScriptRegular();
      case 'Philosopher':
        return isBold
            ? await PdfGoogleFonts.philosopherBold()
            : await PdfGoogleFonts.philosopherRegular();
      case 'Sacramento':
        return await PdfGoogleFonts.sacramentoRegular();
      case 'Satisfy':
        return await PdfGoogleFonts.satisfyRegular();
      case 'Petit Formal Script':
        return await PdfGoogleFonts.petitFormalScriptRegular();
      case 'Tektur':
        return isBold
            ? await PdfGoogleFonts.tekturBold()
            : await PdfGoogleFonts.tekturRegular();
      case 'Eagle Lake':
        return await PdfGoogleFonts.eagleLakeRegular();
      case 'Fugaz One':
        return await PdfGoogleFonts.fugazOneRegular();

      // Hindi Fonts
      case 'Noto Sans Devanagari':
        return isBold
            ? await PdfGoogleFonts.notoSansDevanagariBold()
            : await PdfGoogleFonts.notoSansDevanagariRegular();
      case 'Rozha One':
        return await PdfGoogleFonts.rozhaOneRegular();
      case 'Yatra One':
        return await PdfGoogleFonts.yatraOneRegular();
      case 'Arya':
        return isBold
            ? await PdfGoogleFonts.aryaBold()
            : await PdfGoogleFonts.aryaRegular();
      case 'Rajdhani':
        return isBold
            ? await PdfGoogleFonts.rajdhaniBold()
            : await PdfGoogleFonts.rajdhaniRegular();
      case 'Martel':
        return isBold
            ? await PdfGoogleFonts.martelBold()
            : await PdfGoogleFonts.martelRegular();
      case 'Tiro Devanagari Hindi':
        return await PdfGoogleFonts.tiroDevanagariHindiRegular();
      case 'Poppins':
        return isBold
            ? await PdfGoogleFonts.poppinsBold()
            : await PdfGoogleFonts.poppinsRegular();
      case 'Khand':
        return isBold
            ? await PdfGoogleFonts.khandBold()
            : await PdfGoogleFonts.khandRegular();
      case 'Kalam':
        return isBold
            ? await PdfGoogleFonts.kalamBold()
            : await PdfGoogleFonts.kalamRegular();
      case 'Biryani':
        return isBold
            ? await PdfGoogleFonts.biryaniBold()
            : await PdfGoogleFonts.biryaniRegular();
      case 'Kripa':
        // Fallback to Noto Sans Devanagari
        return isBold
            ? await PdfGoogleFonts.notoSansDevanagariBold()
            : await PdfGoogleFonts.notoSansDevanagariRegular();

      // Urdu / Arabic Fonts
      case 'Marhey':
        return isBold
            ? await PdfGoogleFonts.marheyBold()
            : await PdfGoogleFonts.marheyRegular();
      case 'Lemonada':
        return isBold
            ? await PdfGoogleFonts.lemonadaBold()
            : await PdfGoogleFonts.lemonadaRegular();
      case 'Mada':
        return isBold
            ? await PdfGoogleFonts.madaBold()
            : await PdfGoogleFonts.madaRegular();
      case 'Markazi Text':
        return isBold
            ? await PdfGoogleFonts.markaziTextBold()
            : await PdfGoogleFonts.markaziTextRegular();
      case 'Aref Ruqaa':
        return isBold
            ? await PdfGoogleFonts.arefRuqaaBold()
            : await PdfGoogleFonts.arefRuqaaRegular();
      case 'Rakkas':
        return await PdfGoogleFonts.rakkasRegular();
      case 'Jomhuria':
        return await PdfGoogleFonts.jomhuriaRegular();
      case 'Reem Kufi':
        return isBold
            ? await PdfGoogleFonts.reemKufiBold()
            : await PdfGoogleFonts.reemKufiRegular();
      case 'Lalezar':
        return await PdfGoogleFonts.lalezarRegular();
      case 'El Messiri':
        return isBold
            ? await PdfGoogleFonts.elMessiriBold()
            : await PdfGoogleFonts.elMessiriRegular();
      case 'Almarai':
        return isBold
            ? await PdfGoogleFonts.almaraiBold()
            : await PdfGoogleFonts.almaraiRegular();
      case 'IBM Plex Sans Arabic':
        // Safe fallback using Noto Kufi Arabic regular and bold
        return isBold
            ? await PdfGoogleFonts.notoKufiArabicBold()
            : await PdfGoogleFonts.notoKufiArabicRegular();
      case 'Noto Kufi Arabic':
        return isBold
            ? await PdfGoogleFonts.notoKufiArabicBold()
            : await PdfGoogleFonts.notoKufiArabicRegular();
      case 'Fustat':
        return isBold
            ? await PdfGoogleFonts.fustatBold()
            : await PdfGoogleFonts.fustatRegular();
      case 'Kufam':
        return isBold
            ? await PdfGoogleFonts.kufamBold()
            : await PdfGoogleFonts.kufamRegular();
      case 'Amiri':
        return isBold
            ? await PdfGoogleFonts.amiriBold()
            : await PdfGoogleFonts.amiriRegular();

      default:
        // Absolute fallback
        return isBold
            ? await PdfGoogleFonts.montserratBold()
            : await PdfGoogleFonts.montserratRegular();
    }
  }

  // Dynamic scalable language font preloader
  Future<pw.Font?> loadFontForLanguage(String languageCode, {bool isBold = false}) async {
    final cacheKey = '$languageCode${isBold ? "_bold" : "_reg"}';
    final targetMap = isBold ? _loadedBoldFonts : _loadedFonts;
    if (targetMap.containsKey(languageCode)) {
      return targetMap[languageCode];
    }

    // Resolve any custom/selected font dynamically for all scripts (e.g. English, Hindi, Urdu, etc.)
    final customName = _customFonts[languageCode];
    if (customName != null && customName.isNotEmpty) {
      try {
        final font = await _getGoogleFont(customName, isBold: isBold);
        targetMap[languageCode] = font;
        return font;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error loading custom font $customName for language $languageCode: $e');
        }
      }
    }

    // Dynamic Default Script Fallbacks if no custom font is set
    try {
      pw.Font defaultFont;
      if (languageCode == 'hi') {
        defaultFont = isBold 
            ? await PdfGoogleFonts.notoSansDevanagariBold() 
            : await PdfGoogleFonts.notoSansDevanagariRegular();
      } else if (languageCode == 'ur' || languageCode == 'ar') {
        defaultFont = isBold 
            ? await PdfGoogleFonts.amiriBold() 
            : await PdfGoogleFonts.amiriRegular();
      } else {
        defaultFont = isBold 
            ? await PdfGoogleFonts.montserratBold() 
            : await PdfGoogleFonts.montserratRegular();
      }
      targetMap[languageCode] = defaultFont;
      return defaultFont;
    } catch (_) {
      try {
        final absoluteFallback = languageCode == 'ur' || languageCode == 'ar'
            ? await PdfGoogleFonts.amiriRegular()
            : await PdfGoogleFonts.montserratRegular();
        targetMap[languageCode] = absoluteFallback;
        return absoluteFallback;
      } catch (_) {
        return null;
      }
    }
  }

  // Load Hindi font for PDF generation (kept for backward compatibility, mapped to dynamic locator)
  Future<pw.Font?> loadHindiFont() async {
    // Preload both regular and bold versions into the cache
    await loadFontForLanguage('hi', isBold: true);
    return loadFontForLanguage('hi', isBold: false);
  }

  // Load English font for PDF generation (kept for backward compatibility, mapped to dynamic locator)
  Future<pw.Font?> loadEnglishFont() async {
    // Preload both regular and bold versions into the cache
    await loadFontForLanguage('en', isBold: true);
    return loadFontForLanguage('en', isBold: false);
  }

  // Load Urdu font for PDF generation (kept for backward compatibility, mapped to dynamic locator)
  Future<pw.Font?> loadUrduFont() async {
    // Preload both regular and bold versions into the cache
    await loadFontForLanguage('ur', isBold: true);
    return loadFontForLanguage('ur', isBold: false);
  }

  // Helper to construct a safe, unique font fallback list
  List<pw.Font> _getSafeFontFallback({
    required pw.Font? baseFont,
    required pw.Font? unicodeFont,
    required pw.Font? hindiFont,
    required pw.Font? englishFont,
  }) {
    final List<pw.Font> fallback = [];
    final Set<pw.Font> registered = {};
    if (baseFont != null) {
      registered.add(baseFont);
    }
    
    void addFont(pw.Font? f) {
      if (f == null) return;
      if (registered.contains(f)) return;
      registered.add(f);
      fallback.add(f);
    }
    
    addFont(unicodeFont);
    addFont(hindiFont);
    addFont(englishFont);
    
    return fallback;
  }

  // Generate CSV content
  Future<String> generateCSVContent({
    required DateTime startDate,
    required DateTime endDate,
    AppLocalizations? l10n,
    TransactionFilters? filters,
    String? searchQuery,
    AppCurrency? currency,
    bool includePayablesAndReceivables = true,
  }) async {
    try {
      // Get transactions in date range with details or using filters
      final List<TransactionWithDetails> transactionsWithDetails;
      if (filters != null) {
        transactionsWithDetails = await _transactionsRepository
            .getTransactionsWithDetailsFilteredPaginated(
          filters: filters,
          searchQuery: searchQuery,
          limit: 1000000,
        );
      } else {
        transactionsWithDetails = await _transactionsRepository
            .getTransactionsWithDetailsByDateRange(startDate, endDate);
      }

      final statusHeader = l10n?.status ?? 'Status';

      // Create CSV data
      List<List<dynamic>> csvData = [
        // Header row
        [
          'Date',
          'Type',
          'Amount',
          'Category',
          'Contact',
          'Description',
          statusHeader,
        ],
      ];

      final scaleFactor = currency?.scaleFactor ?? 1.0;
      final divisor = scaleFactor != 0 ? scaleFactor : 1.0;

      // Add transaction rows
      for (var item in transactionsWithDetails) {
        final t = item.transaction;

        // Filter out inactive transactions (unsettled linked entries)
        bool include = true;

        if (!includePayablesAndReceivables &&
            (t.linkedPayableUuid != null || t.linkedReceivableUuid != null)) {
          include = false;
        }

        // Exclude "Paid By" expenses (linked Payable) that are 'PENDING'
        if (t.type == 'EXPENSE' && t.linkedPayableUuid != null) {
          if (item.linkedPayable?.status != 'PAID') {
            include = false;
          }
        }

        // Exclude "Will Receive" incomes (linked Receivable) that are 'PENDING'
        if (t.type == 'INCOME' && t.linkedReceivableUuid != null) {
          if (item.linkedReceivable?.status != 'RECEIVED') {
            include = false;
          }
        }

        if (!include) {
          continue;
        }
        final paymentStatus = _getPaymentStatusLabel(
          linkedPayable: item.linkedPayable,
          linkedReceivable: item.linkedReceivable,
          l10n: l10n,
        );
        final scaledAmount = t.amount / divisor;

        // If description is tabular (itemized), extract only the summary text
        String cleanDescription = t.description ?? '';
        if (TabularParser.isTabular(cleanDescription)) {
          cleanDescription = TabularParser.parse(cleanDescription).$1;
        }

        csvData.add([
          AppDateFormatter.formatDate(t.date, pattern: _dateFormat),
          t.type,
          scaledAmount.toStringAsFixed(currency?.decimalPlaces ?? 2),
          item.category?.name ?? '', // Use name instead of ID
          item.contact?.name ?? '', // Use name instead of ID
          cleanDescription,
          paymentStatus,
        ]);
      }

      // Convert to CSV string
      return const ListToCsvConverter().convert(csvData);
    } catch (e) {
      throw Exception('Error generating CSV: $e');
    }
  }

  // Export transactions to CSV
  Future<String> exportTransactionsToCSV({
    required DateTime startDate,
    required DateTime endDate,
    bool useCache = false,
    TransactionFilters? filters,
    String? searchQuery,
    AppCurrency? currency,
    bool includePayablesAndReceivables = true,
  }) async {
    try {
      final csvString = await generateCSVContent(
        startDate: startDate,
        endDate: endDate,
        filters: filters,
        searchQuery: searchQuery,
        currency: currency,
        includePayablesAndReceivables: includePayablesAndReceivables,
      );

      // Save to file
      final directory = await (useCache
          ? getTemporaryDirectory()
          : getApplicationDocumentsDirectory());
      final fileName =
          'flowpaisa_export_${AppDateFormatter.formatForFileName(DateTime.now())}.csv';
      final file = File('${directory.path}/$fileName');

      // Use UTF-8 with BOM for Excel compatibility with Unicode characters
      final List<int> bytes = [0xEF, 0xBB, 0xBF] + utf8.encode(csvString);
      await file.writeAsBytes(bytes);

      return file.path;
    } catch (e) {
      throw Exception('Error exporting to CSV: $e');
    }
  }

  // Save copy to Downloads
  Future<void> saveToDownloads(String sourceFilePath) async {
    try {
      final sourceFile = File(sourceFilePath);
      if (!await sourceFile.exists()) {
        throw Exception('Source file not found');
      }

      // Handle Android scoped storage
      Directory? downloadsDir;
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        // Fallback if that path doesn't exist (unlikely on standard Android)
        if (!await downloadsDir.exists()) {
          downloadsDir = await getDownloadsDirectory();
        }
      } else {
        downloadsDir = await getDownloadsDirectory();
      }

      if (downloadsDir == null) {
        throw Exception('Downloads directory not available');
      }

      // Ensure directory exists
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final fileName = sourceFilePath.split(Platform.pathSeparator).last;
      String newPath = '${downloadsDir.path}/$fileName';

      // Handle duplicates - detect file extension
      final fileExtension = fileName.contains('.')
          ? fileName.substring(fileName.lastIndexOf('.'))
          : '';
      final nameWithoutExtension = fileExtension.isNotEmpty
          ? fileName.substring(0, fileName.lastIndexOf('.'))
          : fileName;

      int counter = 1;
      while (await File(newPath).exists()) {
        newPath =
            '${downloadsDir.path}/${nameWithoutExtension}_$counter$fileExtension';
        counter++;
      }

      await sourceFile.copy(newPath);
    } catch (e) {
      throw Exception('Error saving to downloads: $e');
    }
  }

  // Share CSV file
  Future<void> shareCSVFile(String filePath) async {
    try {
      // Verify file exists
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('File does not exist at path: $filePath');
      }

      // Use native Android sharing with MediaStore (Android 10+) or FileProvider (older)
      // MediaStore will insert file into Downloads and create a content:// URI
      // FileProvider will create a content:// URI for the file in cache
      if (Platform.isAndroid) {
        final success = await NativeShare.shareFile(filePath);
        if (!success) {
          throw Exception('Native share failed');
        }
      } else {
        // Fallback to share_plus for other platforms
        final xFile = XFile(filePath,
            mimeType: 'text/csv',
            name: filePath.split(Platform.pathSeparator).last);

        final result = await SharePlus.instance.share(ShareParams(
          files: [xFile],
        ));

        if (result.status == ShareResultStatus.dismissed ||
            result.status == ShareResultStatus.unavailable) {
          // Handle or ignore
        }
      }
    } catch (e) {
      throw Exception('Error sharing file: $e');
    }
  }

  // Generate export summary (same logic as PDF/CSV: only include settled
  // linked transactions and count/sum from that filtered set)
  Future<ExportSummary> getExportSummary({
    required DateTime startDate,
    required DateTime endDate,
    TransactionFilters? filters,
    String? searchQuery,
  }) async {
    final List<TransactionWithDetails> transactionsWithDetails;
    if (filters != null) {
      transactionsWithDetails = await _transactionsRepository
          .getTransactionsWithDetailsFilteredPaginated(
        filters: filters,
        searchQuery: searchQuery,
        limit: 1000000,
      );
    } else {
      transactionsWithDetails = await _transactionsRepository
          .getTransactionsWithDetailsByDateRange(startDate, endDate);
    }

    // Same filter as PDF and CSV: exclude expense linked to non-PAID payable,
    // and income linked to non-RECEIVED receivable
    final filtered = transactionsWithDetails.where((item) {
      final t = item.transaction;
      if (t.type == 'EXPENSE' && t.linkedPayableUuid != null) {
        if (item.linkedPayable?.status != 'PAID') return false;
      }
      if (t.type == 'INCOME' && t.linkedReceivableUuid != null) {
        if (item.linkedReceivable?.status != 'RECEIVED') return false;
      }
      return true;
    }).toList();

    double totalIncome = 0;
    double totalExpense = 0;
    int incomeCount = 0;
    int expenseCount = 0;

    for (var item in filtered) {
      final t = item.transaction;
      if (t.type == 'INCOME') {
        totalIncome += t.amount;
        incomeCount++;
      } else {
        totalExpense += t.amount;
        expenseCount++;
      }
    }

    return ExportSummary(
      startDate: startDate,
      endDate: endDate,
      totalTransactions: filtered.length,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      incomeCount: incomeCount,
      expenseCount: expenseCount,
      netBalance: totalIncome - totalExpense,
    );
  }

  // Helper functions to get app colors as PdfColor (class methods for reuse)
  static PdfColor getIncomePdfColor() {
    return PdfColor(
        0x06 / 255.0, 0x5F / 255.0, 0x46 / 255.0); // #065F46 (Darker Green)
  }

  static PdfColor getExpensePdfColor() {
    return PdfColor(
        0x99 / 255.0, 0x1B / 255.0, 0x1B / 255.0); // #991B1B (Darker Red)
  }

  static PdfColor getPayablePdfColor() {
    return PdfColor(0x92 / 255.0, 0x40 / 255.0,
        0x0E / 255.0); // #92400E (Darker Amber/Orange)
  }

  static PdfColor getReceivablePdfColor() {
    return PdfColor(
        0x15 / 255.0, 0x5E / 255.0, 0x75 / 255.0); // #155E75 (Darker Cyan/Blue)
  }

  // Generate PDF document
  Future<pw.Document> generatePDFDocument({
    required DateTime startDate,
    required DateTime endDate,
    String? currencySymbol,
    int decimalPlaces = 2,
    pw.Font? materialIconsFont,
    pw.Font? unicodeFont,
    pw.Font? hindiFont,
    pw.Font? englishFont,
    AppLocalizations? l10n,
    TransactionFilters? filters,
    String? searchQuery,
    AppCurrency? currencyObj,
    bool includePayablesAndReceivables = true,
  }) async {
    final logoSvgString = await ExportService.loadAppReportLogoSvg();

    final payablesRepository = PayablesRepository(_database);
    final receivablesRepository = ReceivablesRepository(_database);

    // Fetch all data
    final List<TransactionWithDetails> transactionsWithDetails;
    if (filters != null) {
      transactionsWithDetails = await _transactionsRepository
          .getTransactionsWithDetailsFilteredPaginated(
        filters: filters,
        searchQuery: searchQuery,
        limit: 1000000,
      );
    } else {
      transactionsWithDetails = await _transactionsRepository
          .getTransactionsWithDetailsByDateRange(startDate, endDate);
    }
    var payablesWithContacts = await payablesRepository
        .getPayablesWithContactsByDateRange(startDate, endDate);
    var receivablesWithContacts = await receivablesRepository
        .getReceivablesWithContactsByDateRange(startDate, endDate);

    if (!includePayablesAndReceivables) {
      payablesWithContacts = [];
      receivablesWithContacts = [];
    }

    // Apply filters to payables and receivables to match screen/UI behavior
    if (filters != null) {
      // 1. If category filter is applied, filter payables/receivables that are linked to transactions of those categories
      if (filters.categoryUuids != null && filters.categoryUuids!.isNotEmpty) {
        payablesWithContacts = payablesWithContacts.where((p) {
          final isLinkedExpenseMatch = p.payable.linkedExpenseUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == p.payable.linkedExpenseUuid);
          final isLinkedIncomeMatch = p.payable.linkedIncomeUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == p.payable.linkedIncomeUuid);
          return isLinkedExpenseMatch || isLinkedIncomeMatch;
        }).toList();

        receivablesWithContacts = receivablesWithContacts.where((r) {
          final isLinkedExpenseMatch = r.receivable.linkedExpenseUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == r.receivable.linkedExpenseUuid);
          final isLinkedIncomeMatch = r.receivable.linkedIncomeUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == r.receivable.linkedIncomeUuid);
          return isLinkedExpenseMatch || isLinkedIncomeMatch;
        }).toList();
      }

      // If tag filter is applied, filter payables/receivables that are linked to transactions of those tags
      if (filters.tagUuids != null && filters.tagUuids!.isNotEmpty) {
        payablesWithContacts = payablesWithContacts.where((p) {
          final isLinkedExpenseMatch = p.payable.linkedExpenseUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == p.payable.linkedExpenseUuid);
          final isLinkedIncomeMatch = p.payable.linkedIncomeUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == p.payable.linkedIncomeUuid);
          return isLinkedExpenseMatch || isLinkedIncomeMatch;
        }).toList();

        receivablesWithContacts = receivablesWithContacts.where((r) {
          final isLinkedExpenseMatch = r.receivable.linkedExpenseUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == r.receivable.linkedExpenseUuid);
          final isLinkedIncomeMatch = r.receivable.linkedIncomeUuid != null && 
              transactionsWithDetails.any((t) => t.transaction.uuid == r.receivable.linkedIncomeUuid);
          return isLinkedExpenseMatch || isLinkedIncomeMatch;
        }).toList();
      }

      // 2. If contact filter is applied
      if (filters.contactUuids != null && filters.contactUuids!.isNotEmpty) {
        payablesWithContacts = payablesWithContacts
            .where((p) => filters.contactUuids!.contains(p.contact?.uuid))
            .toList();
        receivablesWithContacts = receivablesWithContacts
            .where((r) => filters.contactUuids!.contains(r.contact?.uuid))
            .toList();
      }

      // 3. If account filter is applied, payables/receivables are zero/empty on UI
      if (filters.accountUuids != null && filters.accountUuids!.isNotEmpty) {
        payablesWithContacts = [];
        receivablesWithContacts = [];
      }

      // 4. If transaction type filter is active, filter out based on type
      if (filters.type != null && filters.type!.isNotEmpty) {
        if (filters.type == 'INCOME') {
          // If filtering by Income, payables are zero
          payablesWithContacts = [];
        } else if (filters.type == 'EXPENSE') {
          // If filtering by Expense, receivables are zero
          receivablesWithContacts = [];
        }
      }

      // 5. If amount filter is active (minAmount or maxAmount), match the due/pending amounts of payables/receivables
      if (filters.minAmount != null) {
        payablesWithContacts = payablesWithContacts
            .where((p) => p.payable.amount >= filters.minAmount!)
            .toList();
        receivablesWithContacts = receivablesWithContacts
            .where((r) => r.receivable.amount >= filters.minAmount!)
            .toList();
      }
      if (filters.maxAmount != null) {
        payablesWithContacts = payablesWithContacts
            .where((p) => p.payable.amount <= filters.maxAmount!)
            .toList();
        receivablesWithContacts = receivablesWithContacts
            .where((r) => r.receivable.amount <= filters.maxAmount!)
            .toList();
      }

      // 6. If status/relationships filters are active
      if (filters.statusCodes != null && filters.statusCodes!.isNotEmpty) {
        final hasPayableStatus = filters.statusCodes!.contains('PAYABLE');
        final hasReceivableStatus = filters.statusCodes!.contains('RECEIVABLE');
        
        if (!hasPayableStatus) {
          payablesWithContacts = [];
        }
        if (!hasReceivableStatus) {
          receivablesWithContacts = [];
        }
      }
    }

    String? accountNames;
    if (filters != null &&
        filters.accountUuids != null &&
        filters.accountUuids!.isNotEmpty) {
      final accounts = await (_database.select(_database.accounts)
            ..where((t) => t.uuid.isIn(filters.accountUuids!)))
          .get();
      accountNames = accounts.map((a) => a.name).join(', ');
    }

    String? categoryNames;
    if (filters != null &&
        filters.categoryUuids != null &&
        filters.categoryUuids!.isNotEmpty) {
      final categories = await (_database.select(_database.categories)
            ..where((t) => t.uuid.isIn(filters.categoryUuids!)))
          .get();
      categoryNames = categories
          .map((c) => _getLocalizedCategoryName(c.name, l10n))
          .join(', ');
    }

    String? contactNames;
    if (filters != null &&
        filters.contactUuids != null &&
        filters.contactUuids!.isNotEmpty) {
      final contacts = await (_database.select(_database.contacts)
            ..where((t) => t.uuid.isIn(filters.contactUuids!)))
          .get();
      contactNames = contacts.map((c) => c.name).join(', ');
    }

    String? tagNames;
    if (filters != null &&
        filters.tagUuids != null &&
        filters.tagUuids!.isNotEmpty) {
      final tags = await Future.value(<dynamic>[]);
      final containsNoTag = filters.tagUuids!.contains('no_tag');
      final validTagNames = tags.map((t) => t.name).toList();
      if (containsNoTag) {
        validTagNames.add(l10n?.filterWithoutTags ?? 'Without tags');
      }
      tagNames = validTagNames.join(', ');
    }

    final List<pw.TableRow> filterRows = [];
    final isRtl = l10n?.localeName == 'ur' || l10n?.localeName == 'ar';

    if (accountNames != null) {
      filterRows.add(
        _buildLocalizedTableRow(
          [
            _buildText(
              l10n?.account ?? 'Account',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
            _buildText(':',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            _buildText(
              accountNames,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
          ],
          l10n: l10n,
        ),
      );
    }

    if (categoryNames != null) {
      filterRows.add(
        _buildLocalizedTableRow(
          [
            _buildText(
              l10n?.category ?? 'Category',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
            _buildText(':',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            _buildText(
              categoryNames,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
          ],
          l10n: l10n,
        ),
      );
    }

    if (contactNames != null) {
      filterRows.add(
        _buildLocalizedTableRow(
          [
            _buildText(
              l10n?.contact ?? 'Contact',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
            _buildText(':',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            _buildText(
              contactNames,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
          ],
          l10n: l10n,
        ),
      );
    }

    if (tagNames != null) {
      filterRows.add(
        _buildLocalizedTableRow(
          [
            _buildText(
              l10n?.tags ?? 'Tags',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
            _buildText(':',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            _buildText(
              tagNames,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
          ],
          l10n: l10n,
        ),
      );
    }

    if (filters?.type != null) {
      final typeLabel = filters!.type == 'INCOME'
          ? (l10n?.income ?? 'Income')
          : (l10n?.expense ?? 'Expense');
      filterRows.add(
        _buildLocalizedTableRow(
          [
            _buildText(
              l10n?.type ?? 'Type',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
            _buildText(':',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            _buildText(
              typeLabel,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
          ],
          l10n: l10n,
        ),
      );
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      filterRows.add(
        _buildLocalizedTableRow(
          [
            _buildText(
              l10n?.search ?? 'Search',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
            _buildText(':',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            _buildText(
              searchQuery,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
            ),
          ],
          l10n: l10n,
        ),
      );
    }

    // Filter transactions (same logic as CSV export)
    final filteredTransactions = transactionsWithDetails.where((item) {
      final t = item.transaction;
      if (t.type == 'EXPENSE' && t.linkedPayableUuid != null) {
        if (item.linkedPayable?.status != 'PAID') {
          return false;
        }
      }
      if (t.type == 'INCOME' && t.linkedReceivableUuid != null) {
        if (item.linkedReceivable?.status != 'RECEIVED') {
          return false;
        }
      }
      return true;
    }).toList();

    // Calculate summaries
    double totalIncome = 0;
    double totalExpense = 0;
    double totalPayablePending = 0;
    double totalPayablePaid = 0;
    double totalReceivablePending = 0;
    double totalReceivableReceived = 0;

    for (var transaction in filteredTransactions) {
      if (transaction.transaction.type == 'INCOME') {
        totalIncome += transaction.transaction.amount;
      } else {
        totalExpense += transaction.transaction.amount;
      }
    }

    for (var payable in payablesWithContacts) {
      if (payable.payable.status == 'PAID') {
        totalPayablePaid += payable.payable.amount;
      } else {
        totalPayablePending += payable.payable.amount;
      }
    }

    for (var receivable in receivablesWithContacts) {
      if (receivable.receivable.status == 'RECEIVED') {
        totalReceivableReceived += receivable.receivable.amount;
      } else {
        totalReceivablePending += receivable.receivable.amount;
      }
    }

    final currency = currencySymbol ?? '₹';
    String fmt(num amount) {
      if (currencyObj != null) {
        return AmountFormatter.formatWithCurrency(
            amount.toDouble(), currencyObj);
      }
      return AmountFormatter.formatWithCurrency(
          amount.toDouble(), currency, decimalPlaces);
    }

    final dateFormat = AppDateFormatter.getFormatter(_dateFormat);
    final dateTimeFormat = AppDateFormatter.getFormatter('dd MMM yyyy, HH:mm');

    // Create PDF document
    final pdf = pw.Document();

    final isHindiLocale = l10n?.localeName == 'hi';
    final isUrduLocale = l10n?.localeName == 'ur' || l10n?.localeName == 'ar';
    final urduFont = await loadUrduFont();

    final baseFont = isHindiLocale
        ? (hindiFont ?? unicodeFont ?? englishFont)
        : isUrduLocale
            ? (urduFont ?? unicodeFont ?? englishFont)
            : (englishFont ?? unicodeFont);

    final boldFont = isHindiLocale
        ? (_instHindiFontBold ?? _unicodeFontBold ?? baseFont)
        : isUrduLocale
            ? (_loadedBoldFonts['ur'] ?? _unicodeFontBold ?? baseFont)
            : (_instEnglishFontBold ?? _unicodeFontBold ?? baseFont);

    // Set default theme with Unicode font and fallbacks
    final theme = pw.ThemeData.withFont(
      base: baseFont,
      bold: boldFont,
      icons: materialIconsFont,
      fontFallback: _getSafeFontFallback(
        baseFont: baseFont,
        unicodeFont: unicodeFont,
        hindiFont: hindiFont,
        englishFont: englishFont,
      ),
    );

    // Helper function to convert hex color to PdfColor
    PdfColor hexToPdfColor(String hex) {
      hex = hex.replaceAll('#', '');
      if (hex.length == 6) {
        final r = int.parse(hex.substring(0, 2), radix: 16) / 255.0;
        final g = int.parse(hex.substring(2, 4), radix: 16) / 255.0;
        final b = int.parse(hex.substring(4, 6), radix: 16) / 255.0;
        return PdfColor(r, g, b);
      }
      return PdfColors.black;
    }

    // Helper function to get contact color as PdfColor
    PdfColor getContactPdfColor(String name) {
      final color = AppColors.getContactColor(name);
      return PdfColor(color.r, color.g, color.b);
    }

    // Helper function to get initials
    String getInitials(String name) {
      if (name.isEmpty) return '?';
      final parts = name.trim().split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return name[0].toUpperCase();
    }

    final pageTheme = ExportService.buildAppReportPageTheme(
      theme: theme,
      logoSvg: logoSvgString,
    );

    // Add pages
    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        footer: (pw.Context context) => ExportService.buildAppReportFooter(
          context,
          l10n: l10n,
          logoSvg: logoSvgString,
        ),
        build: (pw.Context context) {
          // Capture this reference for use in closure
          final self = this;

          final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

          return [
            // Safe Font Primer - guarantees no registered font has empty character list
            pw.SizedBox(
              width: 1,
              height: 1,
              child: pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  if (unicodeFont != null) pw.Text('ا', style: pw.TextStyle(font: unicodeFont, fontSize: 1, color: PdfColors.white)),
                  if (_unicodeFontBold != null) pw.Text('ا', style: pw.TextStyle(font: _unicodeFontBold, fontSize: 1, color: PdfColors.white)),
                  if (hindiFont != null) pw.Text('अ', style: pw.TextStyle(font: hindiFont, fontSize: 1, color: PdfColors.white)),
                  if (_instHindiFontBold != null) pw.Text('अ', style: pw.TextStyle(font: _instHindiFontBold, fontSize: 1, color: PdfColors.white)),
                  if (englishFont != null) pw.Text('A', style: pw.TextStyle(font: englishFont, fontSize: 1, color: PdfColors.white)),
                  if (_instEnglishFontBold != null) pw.Text('A', style: pw.TextStyle(font: _instEnglishFontBold, fontSize: 1, color: PdfColors.white)),
                  if (materialIconsFont != null) pw.Text(String.fromCharCode(0xe88a), style: pw.TextStyle(font: materialIconsFont, fontSize: 1, color: PdfColors.white)),
                ],
              ),
            ),
            // Header
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: isRtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: double.infinity,
                    alignment: isRtl
                        ? pw.Alignment.centerRight
                        : pw.Alignment.centerLeft,
                    child: _buildText(
                      l10n?.appTitle != null
                          ? '${l10n!.appTitle} ${l10n.exportSummary}'
                          : 'FlowKarobar Export Report',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor(
                            0 / 255.0, 100 / 255.0, 150 / 255.0), // Darker Cyan
                      ),
                      align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Table(
                    columnWidths: {
                      0: const pw.IntrinsicColumnWidth(),
                      1: const pw.FixedColumnWidth(5),
                      2: const pw.IntrinsicColumnWidth(),
                    },
                    children: [
                      _buildLocalizedTableRow(
                        [
                          _buildText(
                            l10n?.createdLabel('').split(':')[0] ??
                                'Generated on',
                            style: pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                          _buildText(':',
                              style: pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700)),
                          _buildText(
                            dateTimeFormat.format(DateTime.now()),
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                        ],
                        l10n: l10n,
                      ),
                      _buildLocalizedTableRow(
                        [
                          _buildText(
                            l10n?.dateRange ?? 'Date Range',
                            style: pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                          _buildText(':',
                              style: pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700)),
                          _buildText(
                            '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                        ],
                        l10n: l10n,
                      ),
                      ...filterRows,
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Overall Summary
            _buildLocalizedHeader(l10n?.summary ?? 'Summary',
                level: 1, l10n: l10n),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                _buildLocalizedTableRow(
                  [
                    _buildTableCell(
                        l10n?.totalTransactions ?? 'Total Transactions',
                        filteredTransactions.length.toString(),
                        null,
                        l10n),
                    _buildTableCell(
                        l10n?.income ?? 'Total Income',
                        fmt(totalIncome),
                        ExportService.getIncomePdfColor(),
                        l10n),
                  ],
                  l10n: l10n,
                ),
                _buildLocalizedTableRow(
                  [
                    _buildTableCell(
                        l10n?.expense ?? 'Total Expense',
                        fmt(totalExpense),
                        ExportService.getExpensePdfColor(),
                        l10n),
                    _buildTableCell(
                        l10n?.netBalance ?? 'Net Balance',
                        fmt(totalIncome - totalExpense),
                        (totalIncome - totalExpense) == 0
                            ? PdfColors.black
                            : (totalIncome - totalExpense) >= 0
                                ? ExportService.getIncomePdfColor()
                                : ExportService.getExpensePdfColor(),
                        l10n),
                  ],
                  l10n: l10n,
                ),
                if (includePayablesAndReceivables) ...[
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.payables ?? 'Payables'} (${l10n?.pending ?? 'Pending'})',
                          fmt(totalPayablePending),
                          ExportService.getPayablePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.payables ?? 'Payables'} (${l10n?.paid ?? 'Paid'})',
                          fmt(totalPayablePaid),
                          ExportService.getPayablePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.receivables ?? 'Receivables'} (${l10n?.pending ?? 'Pending'})',
                          fmt(totalReceivablePending),
                          ExportService.getReceivablePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.receivables ?? 'Receivables'} (${l10n?.receivedLabel ?? 'Received'})',
                          fmt(totalReceivableReceived),
                          ExportService.getReceivablePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                  // Net Payable/Receivable row (only pending amounts)
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          totalPayablePending >= totalReceivablePending
                              ? '${l10n?.netBalance ?? 'Net'} ${l10n?.payable ?? 'Payable'} (${l10n?.pending ?? 'Pending'})'
                              : '${l10n?.netBalance ?? 'Net'} ${l10n?.receivable ?? 'Receivable'} (${l10n?.pending ?? 'Pending'})',
                          fmt((totalPayablePending - totalReceivablePending)
                              .abs()),
                          (totalPayablePending - totalReceivablePending)
                                      .abs() ==
                                  0
                              ? PdfColors.black
                              : totalPayablePending >= totalReceivablePending
                                  ? ExportService.getPayablePdfColor()
                                  : ExportService.getReceivablePdfColor(),
                          l10n),
                      _buildTableCell('', null, null, l10n),
                    ],
                    l10n: l10n,
                  ),
                ],
              ],
            ),
            pw.SizedBox(height: 30),

            // Transactions Section
            _buildLocalizedHeader(l10n?.transactions ?? 'Transactions',
                level: 1, l10n: l10n),
            pw.SizedBox(height: 10),
            if (filteredTransactions.isEmpty)
              _buildText(
                  l10n?.noTransactionsInRange ??
                      'No transactions in this date range.',
                  style: pw.TextStyle(color: PdfColors.grey700),
                  align: isRtl ? pw.TextAlign.right : pw.TextAlign.left)
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: isRtl
                    ? {
                        0: const pw.FixedColumnWidth(70), // Status
                        1: const pw.FlexColumnWidth(3), // Description
                        2: const pw.FlexColumnWidth(2.5), // Contact
                        3: const pw.FlexColumnWidth(2.5), // Category
                        4: const pw.FixedColumnWidth(80), // Amount
                        5: const pw.FixedColumnWidth(45), // Type
                        6: const pw.FixedColumnWidth(65), // Date
                      }
                    : {
                        0: const pw.FixedColumnWidth(65), // Date
                        1: const pw.FixedColumnWidth(45), // Type
                        2: const pw.FixedColumnWidth(80), // Amount
                        3: const pw.FlexColumnWidth(2.5), // Category
                        4: const pw.FlexColumnWidth(2.5), // Contact
                        5: const pw.FlexColumnWidth(3), // Description
                        6: const pw.FixedColumnWidth(70), // Status
                      },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.date ?? 'Date', l10n: l10n),
                      _buildTableHeaderCell(l10n?.type ?? 'Type', l10n: l10n),
                      _buildTableHeaderCell(l10n?.amount ?? 'Amount',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.category ?? 'Category',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.contact ?? 'Contact',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.description ?? 'Description',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.status ?? 'Status',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...filteredTransactions.map((item) {
                    final t = item.transaction;
                    final categoryColor = item.category?.color != null
                        ? hexToPdfColor(item.category!.color!)
                        : PdfColors.grey600;
                    final contactColor = item.contact != null
                        ? getContactPdfColor(item.contact!.name)
                        : PdfColors.grey600;
                    final amountColor = t.type == 'INCOME'
                        ? ExportService.getIncomePdfColor()
                        : ExportService.getExpensePdfColor();
                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(dateFormat.format(t.date),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(_getLocalizedType(t.type, l10n),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(t.amount),
                                style: pw.TextStyle(
                                    fontSize: 9, color: amountColor),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: pw.Row(
                              children: [
                                pw.SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: self._buildCategoryIcon(
                                    item.category?.icon,
                                    categoryColor,
                                    materialIconsFont,
                                    l10n: l10n,
                                  ),
                                ),
                                pw.SizedBox(width: 4),
                                pw.Expanded(
                                  child: _buildText(
                                    _getLocalizedCategoryName(
                                        item.category?.name, l10n),
                                    style: const pw.TextStyle(fontSize: 9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: item.contact != null
                                ? pw.Row(
                                    children: [
                                      pw.Container(
                                        width: 12,
                                        height: 12,
                                        decoration: pw.BoxDecoration(
                                          color: contactColor,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        child: pw.Center(
                                          child: pw.Text(
                                            getInitials(item.contact!.name),
                                            style: pw.TextStyle(
                                                fontSize: 6,
                                                color: PdfColors.white),
                                          ),
                                        ),
                                      ),
                                      pw.SizedBox(width: 4),
                                      pw.Expanded(
                                        child: _buildText(
                                          item.contact!.name,
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                          align: isRtl
                                              ? pw.TextAlign.right
                                              : pw.TextAlign.left,
                                        ),
                                      ),
                                    ],
                                  )
                                : _buildText('-',
                                    style: const pw.TextStyle(fontSize: 9)),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: () {
                              String cleanDescription = t.description ?? '-';
                              if (TabularParser.isTabular(cleanDescription)) {
                                cleanDescription =
                                    TabularParser.parse(cleanDescription).$1;
                                if (cleanDescription.isEmpty) {
                                  cleanDescription = '-';
                                }
                              }
                              return _buildText(
                                cleanDescription,
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left,
                              );
                            }(),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(
                              _getPaymentStatusLabel(
                                linkedPayable: item.linkedPayable,
                                linkedReceivable: item.linkedReceivable,
                                l10n: l10n,
                              ),
                              style: const pw.TextStyle(fontSize: 9),
                              align: isRtl
                                  ? pw.TextAlign.right
                                  : pw.TextAlign.left,
                            ),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
            pw.SizedBox(height: 30),

            // Payables Section
            _buildLocalizedHeader(l10n?.payables ?? 'Payables',
                level: 1, l10n: l10n),
            pw.SizedBox(height: 10),
            if (payablesWithContacts.isEmpty)
              _buildText(
                  l10n?.noPayablesInRange ?? 'No payables in this date range.',
                  style: pw.TextStyle(color: PdfColors.grey700),
                  align: isRtl ? pw.TextAlign.right : pw.TextAlign.left)
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FixedColumnWidth(100),
                  2: const pw.FixedColumnWidth(80),
                  3: const pw.FixedColumnWidth(80),
                  4: const pw.FlexColumnWidth(3),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.contact ?? 'Contact'),
                      _buildTableHeaderCell(l10n?.amount ?? 'Amount'),
                      _buildTableHeaderCell(l10n?.date ?? 'Date'),
                      _buildTableHeaderCell(l10n?.statusPending ?? 'Status',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.description ?? 'Description'),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...payablesWithContacts.map((item) {
                    final p = item.payable;
                    final contactColor = item.contact != null
                        ? getContactPdfColor(item.contact!.name)
                        : PdfColors.grey600;
                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: item.contact != null
                                ? pw.Row(
                                    children: [
                                      pw.Container(
                                        width: 12,
                                        height: 12,
                                        decoration: pw.BoxDecoration(
                                          color: contactColor,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        child: pw.Center(
                                          child: pw.Text(
                                            getInitials(item.contact!.name),
                                            style: pw.TextStyle(
                                                fontSize: 6,
                                                color: PdfColors.white),
                                          ),
                                        ),
                                      ),
                                      pw.SizedBox(width: 4),
                                      pw.Expanded(
                                        child: _buildText(
                                          item.contact!.name,
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                          align: isRtl
                                              ? pw.TextAlign.right
                                              : pw.TextAlign.left,
                                        ),
                                      ),
                                    ],
                                  )
                                : _buildText('-',
                                    style: const pw.TextStyle(fontSize: 9)),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: _buildText(fmt(p.amount),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color: ExportService.getPayablePdfColor())),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(dateFormat.format(p.date),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(
                                _getLocalizedStatus(p.status, l10n),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: () {
                              String cleanDescription = p.description ?? '-';
                              if (TabularParser.isTabular(cleanDescription)) {
                                cleanDescription =
                                    TabularParser.parse(cleanDescription).$1;
                                if (cleanDescription.isEmpty) {
                                  cleanDescription = '-';
                                }
                              }
                              return _buildText(
                                cleanDescription,
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left,
                              );
                            }(),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
            pw.SizedBox(height: 30),

            // Receivables Section
            _buildLocalizedHeader(l10n?.receivables ?? 'Receivables',
                level: 1, l10n: l10n),
            pw.SizedBox(height: 10),
            if (receivablesWithContacts.isEmpty)
              _buildText(
                  l10n?.noReceivablesInRange ??
                      'No receivables in this date range.',
                  style: pw.TextStyle(color: PdfColors.grey700),
                  align: isRtl ? pw.TextAlign.right : pw.TextAlign.left)
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FixedColumnWidth(100),
                  2: const pw.FixedColumnWidth(80),
                  3: const pw.FixedColumnWidth(80),
                  4: const pw.FlexColumnWidth(3),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.contact ?? 'Contact'),
                      _buildTableHeaderCell(l10n?.amount ?? 'Amount'),
                      _buildTableHeaderCell(l10n?.date ?? 'Date'),
                      _buildTableHeaderCell(l10n?.statusPending ?? 'Status',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.description ?? 'Description'),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...receivablesWithContacts.map((item) {
                    final r = item.receivable;
                    final contactColor = item.contact != null
                        ? getContactPdfColor(item.contact!.name)
                        : PdfColors.grey600;
                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: item.contact != null
                                ? pw.Row(
                                    children: [
                                      pw.Container(
                                        width: 12,
                                        height: 12,
                                        decoration: pw.BoxDecoration(
                                          color: contactColor,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        child: pw.Center(
                                          child: pw.Text(
                                            getInitials(item.contact!.name),
                                            style: pw.TextStyle(
                                                fontSize: 6,
                                                color: PdfColors.white),
                                          ),
                                        ),
                                      ),
                                      pw.SizedBox(width: 4),
                                      pw.Expanded(
                                        child: _buildText(
                                          item.contact!.name,
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                          align: isRtl
                                              ? pw.TextAlign.right
                                              : pw.TextAlign.left,
                                        ),
                                      ),
                                    ],
                                  )
                                : _buildText('-',
                                    style: const pw.TextStyle(fontSize: 9)),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: _buildText(fmt(r.amount),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color:
                                        ExportService.getReceivablePdfColor())),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(dateFormat.format(r.date),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(
                                _getLocalizedStatus(r.status, l10n),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: () {
                              String cleanDescription = r.description ?? '-';
                              if (TabularParser.isTabular(cleanDescription)) {
                                cleanDescription =
                                    TabularParser.parse(cleanDescription).$1;
                                if (cleanDescription.isEmpty) {
                                  cleanDescription = '-';
                                }
                              }
                              return _buildText(
                                cleanDescription,
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left,
                              );
                            }(),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
          ];
        },
      ),
    );

    return pdf;
  }

  // Helper method to build category icon
  pw.Widget _buildCategoryIcon(
      String? iconCodePoint, PdfColor color, pw.Font? font,
      {AppLocalizations? l10n}) {
    // Try to parse icon codePoint and render with Material Icons font
    if (font != null && iconCodePoint != null && iconCodePoint.isNotEmpty) {
      int? codePoint = int.tryParse(iconCodePoint);
      if (codePoint == null) {
        final iconData = IconHelper.getIconData(iconCodePoint);
        if (iconData != null) {
          codePoint = iconData.codePoint;
        }
      }
      if (codePoint != null) {
        // Material Icons use private Unicode range 0xe000 and above
        // Validate codePoint is in valid range
        if (codePoint >= 0xe000) {
          // Use pw.Icon widget with pw.IconData wrapped in circular container
          // to match avatar appearance (12x12 with colored background)
          return pw.SizedBox(
            width: 12,
            height: 12,
            child: pw.Container(
              width: 12,
              height: 12,
              decoration: pw.BoxDecoration(
                color: color,
                shape: pw.BoxShape.circle,
              ),
              child: pw.Center(
                child: pw.Icon(
                  pw.IconData(codePoint),
                  font: font,
                  size: 8,
                  color: PdfColors.white,
                ),
              ),
            ),
          );
        }
      }
    }
    // Fallback to colored circle if font is not available or codePoint is invalid
    return pw.SizedBox(
      width: 12,
      height: 12,
      child: pw.Container(
        width: 12,
        height: 12,
        decoration: pw.BoxDecoration(
          color: color,
          shape: pw.BoxShape.circle,
        ),
      ),
    );
  }

  // Helper method to build a table row with RTL support
  pw.TableRow _buildLocalizedTableRow(List<pw.Widget> children,
      {AppLocalizations? l10n, pw.BoxDecoration? decoration}) {
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);
    return pw.TableRow(
      decoration: decoration,
      children: isRtl ? children.reversed.toList() : children,
    );
  }

  // Helper method to build a header with RTL support
  pw.Widget _buildLocalizedHeader(String text,
      {int level = 1, AppLocalizations? l10n, pw.TextStyle? style}) {
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);
    return pw.Header(
      level: level,
      child: pw.Container(
        width: double.infinity,
        alignment: isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: _buildText(
          text,
          style: style ??
              pw.TextStyle(
                fontSize: level == 0 ? 24 : 18,
                fontWeight: pw.FontWeight.bold,
                color: level == 0
                    ? const PdfColor(0 / 255.0, 100 / 255.0, 150 / 255.0)
                    : null,
              ),
          align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
        ),
      ),
    );
  }

  // Helper methods for table cells
  pw.Widget _buildTableCell(String text,
      [String? value, PdfColor? color, AppLocalizations? l10n]) {
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

    final children = [
      _buildText(text,
          style: const pw.TextStyle(fontSize: 10),
          align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
      if (value != null)
        _buildText(value,
            style: pw.TextStyle(
                fontSize: 10, fontWeight: pw.FontWeight.bold, color: color),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
    ];

    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: isRtl ? children.reversed.toList() : children,
      ),
    );
  }

  pw.Widget _buildTableHeaderCell(String text, {String? value, PdfColor? color, AppLocalizations? l10n}) {
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);
    
    final children = [
      _buildText(text,
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
      if (value != null)
        _buildText(value,
            style: pw.TextStyle(
                fontSize: 10, fontWeight: pw.FontWeight.bold, color: color),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
    ];

    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: isRtl ? children.reversed.toList() : children,
      ),
    );
  }

  // Helper method to build text with RTL and character shaping support
  pw.Widget _buildText(String text,
      {pw.TextStyle? style, pw.TextAlign? align}) {
    if (Bidi.hasAnyRtl(text)) {
      List<String> parts = text.split(' ');
      List<pw.Widget> widgets = [];
      for (String part in parts) {
        if (Bidi.hasAnyRtl(part)) {
          // 1. Reshape to get the connected glyphs
          final reshaped = _reshaper.reshape(part);
          String fixedRtl = reshaped;
          final isBold = style?.fontWeight == pw.FontWeight.bold;
          final fontToUse = isBold ? (_unicodeFontBold ?? _unicodeFont) : _unicodeFont;
          widgets.add(pw.Text(fixedRtl,
              style: style?.copyWith(font: fontToUse), textAlign: align));
        } else {
          widgets.add(pw.Text(part, style: style, textAlign: align));
        }
      }

      return pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Wrap(
          children: widgets.toList(),
        ),
      );
    }

    return pw.Text(
      text,
      style: style,
      textAlign: align ?? pw.TextAlign.left,
    );
  }

  // A helper to reverse the string while keeping numbers/English intact
  // String _logicalToVisual(String input) { ... }

  // Export transactions to PDF
  Future<Uint8List> exportTransactionsToPDF({
    required DateTime startDate,
    required DateTime endDate,
    String? currencySymbol,
    int decimalPlaces = 2,
    AppLocalizations? l10n,
    TransactionFilters? filters,
    String? searchQuery,
    AppCurrency? currency,
    bool includePayablesAndReceivables = true,
  }) async {
    try {
      // Load Material Icons and Unicode fonts
      final materialIconsFont = await loadMaterialIconsFont();
      final unicodeFont = await loadUnicodeFont();
      final hindiFont = await loadHindiFont();
      final englishFont = await loadEnglishFont();

      final pdf = await generatePDFDocument(
        startDate: startDate,
        endDate: endDate,
        currencySymbol: currencySymbol,
        decimalPlaces: decimalPlaces,
        materialIconsFont: materialIconsFont,
        unicodeFont: unicodeFont,
        hindiFont: hindiFont,
        englishFont: englishFont,
        l10n: l10n,
        filters: filters,
        searchQuery: searchQuery,
        currencyObj: currency,
        includePayablesAndReceivables: includePayablesAndReceivables,
      );
      return await pdf.save();
    } catch (e) {
      throw Exception('Error generating PDF: $e');
    }
  }

  // Save PDF to file
  Future<String> savePDFToFile({
    required DateTime startDate,
    required DateTime endDate,
    String? currencySymbol,
    int decimalPlaces = 2,
    bool useCache = false,
    AppLocalizations? l10n,
    TransactionFilters? filters,
    String? searchQuery,
    AppCurrency? currency,
    bool includePayablesAndReceivables = true,
  }) async {
    try {
      final pdfBytes = await exportTransactionsToPDF(
        startDate: startDate,
        endDate: endDate,
        currencySymbol: currencySymbol,
        decimalPlaces: decimalPlaces,
        l10n: l10n,
        filters: filters,
        searchQuery: searchQuery,
        currency: currency,
        includePayablesAndReceivables: includePayablesAndReceivables,
      );

      final directory = await (useCache
          ? getTemporaryDirectory()
          : getApplicationDocumentsDirectory());
      final fileName =
          'flowpaisa_export_${AppDateFormatter.formatForFileName(DateTime.now())}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(pdfBytes);

      return file.path;
    } catch (e) {
      throw Exception('Error saving PDF: $e');
    }
  }

  // Generate PDF containing all transactions with attachments and their physical files
  Future<Uint8List> exportTransactionsWithAttachmentsToPDF({
    String? currencySymbol,
    int decimalPlaces = 2,
    AppLocalizations? l10n,
    AppCurrency? currencyObj,
    DateTime? startDate,
    DateTime? endDate,
    TransactionFilters? filters,
    String? searchQuery,
  }) async {
    try {
      // 1. Load fonts and logo
      final unicodeFont = await loadUnicodeFont();
      final hindiFont = await loadHindiFont();
      final englishFont = await loadEnglishFont();
      final materialIconsFont = await loadMaterialIconsFont();

      final logoSvgString = await ExportService.loadAppReportLogoSvg();

      // Query the matching transactions using the centralized repository query
      final List<TransactionWithDetails> filteredTransactions;
      if (filters != null) {
        filteredTransactions = await _transactionsRepository
            .getTransactionsWithDetailsFilteredPaginated(
          filters: filters,
          searchQuery: searchQuery,
          limit: 1000000,
        );
      } else {
        final actualFilters = TransactionFilters(
          startDate: startDate,
          endDate: endDate,
        );
        filteredTransactions = await _transactionsRepository
            .getTransactionsWithDetailsFilteredPaginated(
          filters: actualFilters,
          searchQuery: searchQuery,
          limit: 1000000,
        );
      }

      final matchingTxUuids = filteredTransactions.map((tx) => tx.transaction.uuid).toSet();
      final txMap = {for (final tx in filteredTransactions) tx.transaction.uuid: tx};

      // 2. Fetch all active documents
      final List<TransactionDocument> documents = [];

      final appDir = await getApplicationDocumentsDirectory();
      final docDir = Directory(p.join(appDir.path, 'documents', _transactionsRepository.cashbookId));

      // Group by transactionUuid, only for matching transactions
      final Map<String, List<TransactionDocument>> groupedDocs = {};
      for (final doc in documents) {
        if (matchingTxUuids.contains(doc.transactionUuid)) {
          groupedDocs.putIfAbsent(doc.transactionUuid, () => []).add(doc);
        }
      }

      if (kDebugMode) {
        print('ExportService: Grouped documents by transactionUuid. Count: ${groupedDocs.length}');
      }

      // Construct transaction list with attachments cleanly and efficiently
      final List<
          ({
            TransactionWithDetails details,
            List<TransactionDocument> docs
          })> transactionsWithAttachments = [];
      for (final entry in groupedDocs.entries) {
        final details = txMap[entry.key];
        if (details != null) {
          transactionsWithAttachments.add((details: details, docs: entry.value));
        }
      }

      if (kDebugMode) {
        print('ExportService: Transactions with attachments after filtering. Count: ${transactionsWithAttachments.length}');
      }

      // Sort by transaction date descending
      transactionsWithAttachments.sort((a, b) =>
          b.details.transaction.date.compareTo(a.details.transaction.date));

      // 3. Pre-load attachment files asynchronously
      if (kDebugMode) {
        print('ExportService: Preloading attachments from directory: ${docDir.path}');
      }

      final List<
          ({
            TransactionWithDetails details,
            List<
                ({
                  TransactionDocument doc,
                  List<Uint8List> pagesBytes,
                  bool isImage,
                  bool isPdf,
                  Uint8List? originalPdfBytes, // Store original PDF bytes
                })> attachments,
          })> preloadedData = [];

      for (final item in transactionsWithAttachments) {
        final List<
            ({
              TransactionDocument doc,
              List<Uint8List> pagesBytes,
              bool isImage,
              bool isPdf,
              Uint8List? originalPdfBytes,
            })> attachments = [];
        for (final doc in item.docs) {
          final file = File(p.join(docDir.path, doc.fileName));
          final List<Uint8List> pagesBytes = [];
          Uint8List? originalPdfBytes;
          bool isImage = false;
          bool isPdf = false;

          final fileExists = await file.exists();
          if (kDebugMode) {
            print('ExportService: Checking attachment file: ${file.path}. Exists: $fileExists');
          }

          if (fileExists) {
            final mime = (doc.mimeType ?? '').toLowerCase();
            final isImgType = mime.startsWith('image/') ||
                ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(p
                    .extension(doc.originalName)
                    .replaceAll('.', '')
                    .toLowerCase());
            final isPdfType = mime == 'application/pdf' ||
                p.extension(doc.originalName).toLowerCase() == '.pdf';

            if (isImgType) {
              isImage = true;
              try {
                final imgBytes = await file.readAsBytes();
                pagesBytes.add(imgBytes);
              } catch (e) {
                if (kDebugMode) print('Error reading image file: $e');
              }
            } else if (isPdfType) {
              isPdf = true;
              try {
                originalPdfBytes = await file.readAsBytes();
                // Rasterize ONLY the first page of the PDF for a thumbnail preview
                await for (final page in Printing.raster(originalPdfBytes, pages: [0], dpi: 100)) {
                  final pagePng = await page.toPng();
                  pagesBytes.add(pagePng);
                  break; // Just in case, only take the first page
                }
              } catch (e) {
                if (kDebugMode) print('Error reading/rasterizing PDF file: $e');
              }
            }
          }
          attachments.add(
              (doc: doc, pagesBytes: pagesBytes, isImage: isImage, isPdf: isPdf, originalPdfBytes: originalPdfBytes));
        }
        preloadedData.add((details: item.details, attachments: attachments));
      }

      // Set default theme with Unicode font and fallbacks
      final isHindiLocale = l10n?.localeName == 'hi';
      final isUrduLocale = l10n?.localeName == 'ur' || l10n?.localeName == 'ar';
      final urduFont = await loadUrduFont();

      final baseFont = isHindiLocale
          ? (hindiFont ?? unicodeFont ?? englishFont)
          : isUrduLocale
              ? (urduFont ?? unicodeFont ?? englishFont)
              : (englishFont ?? unicodeFont);

      final boldFont = isHindiLocale
          ? (_instHindiFontBold ?? _unicodeFontBold ?? baseFont)
          : isUrduLocale
              ? (_loadedBoldFonts['ur'] ?? _unicodeFontBold ?? baseFont)
              : (_instEnglishFontBold ?? _unicodeFontBold ?? baseFont);

      final theme = pw.ThemeData.withFont(
        base: baseFont,
        bold: boldFont,
        icons: materialIconsFont,
        fontFallback: _getSafeFontFallback(
          baseFont: baseFont,
          unicodeFont: unicodeFont,
          hindiFont: hindiFont,
          englishFont: englishFont,
        ),
      );

      final pageTheme = ExportService.buildAppReportPageTheme(
        theme: theme,
        logoSvg: logoSvgString,
        margin: const pw.EdgeInsets.all(32),
      );

      final List<Uint8List> pdfParts = [];

      if (preloadedData.isEmpty) {
        final pdf = pw.Document();
        pdf.addPage(
          pw.MultiPage(
            pageTheme: pageTheme,
            footer: (pw.Context context) => ExportService.buildAppReportFooter(
              context,
              l10n: l10n,
              logoSvg: logoSvgString,
            ),
            build: (pw.Context context) => [
              pw.Center(
                child: _buildText(
                  l10n?.noTransactionsWithAttachments ?? 'No transactions with attachments found.',
                  style: pw.TextStyle(fontSize: 14, color: PdfColors.grey600),
                ),
              ),
            ],
          ),
        );
        final bytes = await pdf.save();
        pdfParts.add(bytes);
      } else {
        bool isFirstPage = true;
        for (final item in preloadedData) {
          final formattedAmount = AmountFormatter.formatWithCurrency(
            item.details.transaction.amount.toDouble(),
            currencyObj,
          );
          final categoryName =
              _getLocalizedCategoryName(item.details.category?.name, l10n);

          final currentIsFirstPage = isFirstPage;
          isFirstPage = false;

          final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

          // 1. Generate the transaction details part
          final pdf = pw.Document();
          pdf.addPage(
            pw.MultiPage(
              pageTheme: pageTheme,
              header: (pw.Context context) {
                final appTitle = l10n?.appTitle ?? 'FlowKarobar';
                final reportTitle = l10n?.exportPdfWithAttachments ?? 'Transactions with Attachments';
                return pw.Container(
                  alignment: isRtl ? pw.Alignment.centerLeft : pw.Alignment.centerRight,
                  margin: const pw.EdgeInsets.only(bottom: 20),
                  child: _buildText(
                    '$appTitle - $reportTitle',
                    style: pw.TextStyle(color: PdfColors.grey500, fontSize: 9),
                  ),
                );
              },
              footer: (pw.Context context) => ExportService.buildAppReportFooter(
                context,
                l10n: l10n,
                logoSvg: logoSvgString,
                center: _buildText(
                  '$categoryName • $formattedAmount',
                  style: pw.TextStyle(
                    color: PdfColors.grey600,
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              build: (pw.Context context) {
                final List<pw.Widget> pageWidgets = [];

                // Safe Font Primer - guarantees no registered font has empty character list
                pageWidgets.add(
                  pw.SizedBox(
                    width: 1,
                    height: 1,
                    child: pw.Row(
                      mainAxisSize: pw.MainAxisSize.min,
                      children: [
                        if (unicodeFont != null) pw.Text('ا', style: pw.TextStyle(font: unicodeFont, fontSize: 1, color: PdfColors.white)),
                        if (_unicodeFontBold != null) pw.Text('ا', style: pw.TextStyle(font: _unicodeFontBold, fontSize: 1, color: PdfColors.white)),
                        if (hindiFont != null) pw.Text('अ', style: pw.TextStyle(font: hindiFont, fontSize: 1, color: PdfColors.white)),
                        if (_instHindiFontBold != null) pw.Text('अ', style: pw.TextStyle(font: _instHindiFontBold, fontSize: 1, color: PdfColors.white)),
                        if (englishFont != null) pw.Text('A', style: pw.TextStyle(font: englishFont, fontSize: 1, color: PdfColors.white)),
                        if (_instEnglishFontBold != null) pw.Text('A', style: pw.TextStyle(font: _instEnglishFontBold, fontSize: 1, color: PdfColors.white)),
                        if (materialIconsFont != null) pw.Text(String.fromCharCode(0xe88a), style: pw.TextStyle(font: materialIconsFont, fontSize: 1, color: PdfColors.white)),
                      ],
                    ),
                  ),
                );

                // Title on the first page of the document
                if (currentIsFirstPage) {
                  pageWidgets.add(
                    pw.Container(
                      margin: const pw.EdgeInsets.only(bottom: 24),
                      child: pw.Column(
                        crossAxisAlignment: isRtl
                            ? pw.CrossAxisAlignment.end
                            : pw.CrossAxisAlignment.start,
                        children: [
                          _buildText(
                            l10n?.transactionsAttachmentReport ?? 'Transactions Attachment Report',
                            style: pw.TextStyle(
                              fontSize: 24,
                              fontWeight: pw.FontWeight.bold,
                              color: const PdfColor(
                                  0 / 255.0, 100 / 255.0, 150 / 255.0),
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Row(
                            mainAxisAlignment: isRtl ? pw.MainAxisAlignment.end : pw.MainAxisAlignment.start,
                            children: isRtl
                                ? [
                                    _buildText(
                                      AppDateFormatter.formatDate(DateTime.now()),
                                      style: pw.TextStyle(
                                          fontSize: 10, color: PdfColors.grey600),
                                    ),
                                    pw.SizedBox(width: 4),
                                    _buildText(
                                      l10n != null ? l10n.generatedOn('').trim() : 'Generated on',
                                      style: pw.TextStyle(
                                          fontSize: 10, color: PdfColors.grey600),
                                    ),
                                  ]
                                : [
                                    _buildText(
                                      l10n != null ? l10n.generatedOn('').trim() : 'Generated on',
                                      style: pw.TextStyle(
                                          fontSize: 10, color: PdfColors.grey600),
                                    ),
                                    pw.SizedBox(width: 4),
                                    _buildText(
                                      AppDateFormatter.formatDate(DateTime.now()),
                                      style: pw.TextStyle(
                                          fontSize: 10, color: PdfColors.grey600),
                                    ),
                                  ],
                          ),
                        ],
                      ),
                    ),
                  );
                  pageWidgets.add(pw.Divider(color: PdfColors.grey300, thickness: 1));
                  pageWidgets.add(pw.SizedBox(height: 16));
                }

                pageWidgets.addAll(
                  _buildTransactionAttachmentBlock(
                    item.details,
                    item.attachments,
                    l10n,
                    currencySymbol,
                    decimalPlaces,
                    currencyObj,
                  ),
                );

                // Now, check if there are any image attachments
                final imageAttachments = item.attachments.where((att) => att.isImage).toList();
                if (imageAttachments.isNotEmpty) {
                  // Set a safe maximum printable height for each image on A4 (841.89) minus margins (64) and header/footer (60) which is ~717.
                  // Non-image elements (header, padding, borders, spacing) take ~67.
                  // By setting maxHeight to 600, each image is allowed to expand to cover the page fully.
                  // If there are multiple images, they will naturally print on separate pages unless they are naturally small enough to fit together without being scaled down.
                  final double maxHeight = 600;

                  for (final att in imageAttachments) {
                    if (att.pagesBytes.isNotEmpty) {
                      pageWidgets.add(
                        pw.Inseparable(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              // Attachment Header
                              pw.Container(
                                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: const pw.BoxDecoration(
                                  color: PdfColors.grey200,
                                  borderRadius: pw.BorderRadius.vertical(top: pw.Radius.circular(8)),
                                ),
                                child: pw.Row(
                                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                  children: [
                                    pw.Expanded(
                                      child: _buildText(
                                        att.doc.originalName,
                                        style: pw.TextStyle(
                                          fontSize: 10,
                                          fontWeight: pw.FontWeight.bold,
                                          color: PdfColors.grey800,
                                        ),
                                      ),
                                    ),
                                    _buildText(
                                      _formatFileSize(att.doc.fileSize),
                                      style: const pw.TextStyle(
                                        fontSize: 9,
                                        color: PdfColors.grey600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Full Image Content
                              pw.Container(
                                width: double.infinity,
                                padding: const pw.EdgeInsets.all(12),
                                decoration: const pw.BoxDecoration(
                                  border: pw.Border(
                                    left: pw.BorderSide(color: PdfColors.grey200, width: 1),
                                    right: pw.BorderSide(color: PdfColors.grey200, width: 1),
                                    bottom: pw.BorderSide(color: PdfColors.grey200, width: 1),
                                  ),
                                ),
                                child: pw.Center(
                                  child: pw.Container(
                                    constraints: pw.BoxConstraints(maxHeight: maxHeight),
                                    child: pw.Image(
                                      pw.MemoryImage(att.pagesBytes.first),
                                      fit: pw.BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                              pw.SizedBox(height: 16),
                            ],
                          ),
                        ),
                      );
                    }
                  }
                }

                return pageWidgets;
              },
            ),
          );

          final detailsBytes = await pdf.save();
          pdfParts.add(detailsBytes);

          // 2. Append PDF attachments immediately after this transaction details block
          for (final att in item.attachments) {
            if (att.isPdf && att.originalPdfBytes != null) {
              pdfParts.add(att.originalPdfBytes!);
            }
          }
        }
      }

      Uint8List finalPdfBytes;
      if (pdfParts.length == 1) {
        finalPdfBytes = pdfParts.first;
      } else {
        try {
          final sf.PdfDocument destDocument = sf.PdfDocument();
          // Disable default margins on the destination document to prevent template shrinking/clipping
          destDocument.pageSettings.margins.all = 0;
          
          for (final pdfBytes in pdfParts) {
            final sf.PdfDocument sourceDocument = sf.PdfDocument(inputBytes: pdfBytes);
            for (int i = 0; i < sourceDocument.pages.count; i++) {
              final sf.PdfPage page = sourceDocument.pages[i];
              final sf.PdfTemplate template = page.createTemplate();
              
              // Add a page with matching size to prevent cutting off
              final sf.PdfPage destPage = destDocument.pages.add();
              destPage.graphics.drawPdfTemplate(
                template, 
                const Offset(0, 0), 
                Size(destPage.size.width, destPage.size.height),
              );
            }
            sourceDocument.dispose();
          }
          
          final List<int> mergedBytes = await destDocument.save();
          destDocument.dispose();
          finalPdfBytes = Uint8List.fromList(mergedBytes);
        } catch (e) {
          if (kDebugMode) {
            print('Error merging PDFs sequentially using Syncfusion: $e');
          }
          // Fallback to the first details part if merge fails
          finalPdfBytes = pdfParts.first;
        }
      }

      return finalPdfBytes;
    } catch (e) {
      throw Exception('Error generating attachments PDF: $e');
    }
  }

  List<pw.Widget> _buildTransactionAttachmentBlock(
    TransactionWithDetails details,
    List<
            ({
              TransactionDocument doc,
              List<Uint8List> pagesBytes,
              bool isImage,
              bool isPdf,
              Uint8List? originalPdfBytes,
            })>
        attachments,
    AppLocalizations? l10n,
    String? currencySymbol,
    int decimalPlaces,
    AppCurrency? currencyObj,
  ) {
    final isIncome = details.transaction.type == 'INCOME';
    final amountColor = isIncome ? PdfColors.green700 : PdfColors.red700;

    // Format amount
    final formattedAmount = AmountFormatter.formatWithCurrency(
      details.transaction.amount.toDouble(),
      currencyObj,
    );

    final List<pw.Widget> widgets = [];

    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

    // 1. Transaction Card
    widgets.add(
      pw.Container(
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
          border: pw.Border.all(color: PdfColors.grey300, width: 1),
        ),
        padding: const pw.EdgeInsets.all(16),
        child: pw.Column(
          crossAxisAlignment: isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: isRtl
                  ? [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _buildText(
                            formattedAmount,
                            style: pw.TextStyle(
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold,
                              color: amountColor,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          _buildText(
                            AppDateFormatter.formatDate(details.transaction.date),
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey600),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          _buildText(
                            _getLocalizedCategoryName(details.category?.name, l10n),
                            style: pw.TextStyle(
                                fontSize: 14, fontWeight: pw.FontWeight.bold),
                          ),
                          pw.SizedBox(height: 4),
                          _buildText(
                            details.account?.name ?? 'Cashbook',
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey600),
                          ),
                        ],
                      ),
                    ]
                  : [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _buildText(
                            _getLocalizedCategoryName(details.category?.name, l10n),
                            style: pw.TextStyle(
                                fontSize: 14, fontWeight: pw.FontWeight.bold),
                          ),
                          pw.SizedBox(height: 4),
                          _buildText(
                            details.account?.name ?? 'Cashbook',
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey600),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          _buildText(
                            formattedAmount,
                            style: pw.TextStyle(
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold,
                              color: amountColor,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          _buildText(
                            AppDateFormatter.formatDate(details.transaction.date),
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey600),
                          ),
                        ],
                      ),
                    ],
            ),
            if (details.contact != null ||
                details.transaction.description != null) ...[
              pw.SizedBox(height: 12),
              pw.Divider(color: PdfColors.grey300, thickness: 0.5),
              pw.SizedBox(height: 8),
              if (details.contact != null)
                pw.Row(
                  mainAxisAlignment: isRtl ? pw.MainAxisAlignment.end : pw.MainAxisAlignment.start,
                  children: isRtl
                      ? [
                          pw.Expanded(
                            child: _buildText(
                              details.contact!.name,
                              style: const pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700),
                            ),
                          ),
                          _buildText(
                            '${l10n?.contact ?? "Contact"}: ',
                            style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey700),
                          ),
                        ]
                      : [
                          _buildText(
                            '${l10n?.contact ?? "Contact"}: ',
                            style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey700),
                          ),
                          pw.Expanded(
                            child: _buildText(
                              details.contact!.name,
                              style: const pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700),
                            ),
                          ),
                        ],
                ),
              if (details.transaction.description != null &&
                  details.transaction.description!.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: isRtl ? pw.MainAxisAlignment.end : pw.MainAxisAlignment.start,
                  children: isRtl
                      ? [
                          pw.Expanded(
                            child: _buildText(
                              TabularParser.isTabular(details.transaction.description)
                                  ? TabularParser.parse(details.transaction.description).$1
                                  : details.transaction.description!,
                              style: const pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700),
                            ),
                          ),
                          _buildText(
                            '${l10n?.description ?? "Description"}: ',
                            style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey700),
                          ),
                        ]
                      : [
                          _buildText(
                            '${l10n?.description ?? "Description"}: ',
                            style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey700),
                          ),
                          pw.Expanded(
                            child: _buildText(
                              TabularParser.isTabular(details.transaction.description)
                                  ? TabularParser.parse(details.transaction.description).$1
                                  : details.transaction.description!,
                              style: const pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700),
                            ),
                          ),
                        ],
                ),
              ],
            ],
          ],
        ),
      ),
    );

    widgets.add(pw.SizedBox(height: 12));

    // 2. Attachments Header
    widgets.add(
      pw.Padding(
        padding: const pw.EdgeInsets.only(left: 8),
        child: _buildText(
          '${l10n?.attachments ?? "Attachments"} (${attachments.length}):',
          style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey800),
        ),
      ),
    );
    widgets.add(pw.SizedBox(height: 8));

    // 3. Render each attachment
    for (final att in attachments) {
      // Create a single, cohesive container for the attachment to keep the header and content together
      widgets.add(
        pw.Inseparable(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Render attachment metadata header
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: const pw.BoxDecoration(
                  color: PdfColors.grey200,
                  borderRadius: pw.BorderRadius.vertical(top: pw.Radius.circular(8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: _buildText(
                        att.doc.originalName,
                        style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey800),
                      ),
                    ),
                    _buildText(
                      _formatFileSize(att.doc.fileSize),
                      style: const pw.TextStyle(
                          fontSize: 9, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ),
              // Render the content (images or pages)
              if (att.isImage)
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      left: pw.BorderSide(color: PdfColors.grey200, width: 1),
                      right: pw.BorderSide(color: PdfColors.grey200, width: 1),
                      bottom: pw.BorderSide(color: PdfColors.grey200, width: 1),
                    ),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      if (att.pagesBytes.isNotEmpty)
                        pw.Container(
                          width: 45,
                          height: 60,
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                          ),
                          child: pw.Image(
                            pw.MemoryImage(att.pagesBytes.first),
                            fit: pw.BoxFit.cover,
                          ),
                        )
                      else
                        pw.Container(
                          width: 45,
                          height: 60,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey100,
                            border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                          ),
                          child: pw.Center(
                            child: pw.Container(
                              width: 16,
                              height: 20,
                              decoration: const pw.BoxDecoration(
                                color: PdfColors.grey300,
                              ),
                              child: pw.Center(
                                child: pw.Text(
                                  'IMG',
                                  style: pw.TextStyle(
                                    fontSize: 6,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      pw.SizedBox(width: 12),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            _buildText(
                              l10n?.attachmentFile ?? 'Image Attachment',
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey800,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            _buildText(
                              l10n?.imageAppendedMessage ?? 'Image Attachment (Appended on the next page)',
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else if (att.isPdf)
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      left: pw.BorderSide(color: PdfColors.grey200, width: 1),
                      right: pw.BorderSide(color: PdfColors.grey200, width: 1),
                      bottom: pw.BorderSide(color: PdfColors.grey200, width: 1),
                    ),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      if (att.pagesBytes.isNotEmpty)
                        pw.Container(
                          width: 45,
                          height: 60,
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                          ),
                          child: pw.Image(
                            pw.MemoryImage(att.pagesBytes.first),
                            fit: pw.BoxFit.cover,
                          ),
                        )
                      else
                        pw.Container(
                          width: 45,
                          height: 60,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey100,
                            border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                          ),
                          child: pw.Center(
                            child: pw.Container(
                              width: 16,
                              height: 20,
                              decoration: const pw.BoxDecoration(
                                color: PdfColors.grey300,
                              ),
                              child: pw.Center(
                                child: pw.Text(
                                  'PDF',
                                  style: pw.TextStyle(
                                    fontSize: 6,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      pw.SizedBox(width: 12),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            _buildText(
                              l10n?.exportPdfWithAttachments ?? 'PDF Document',
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey800,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            _buildText(
                              l10n?.pdfAppendedMessage ?? 'PDF Document (Appended natively after this card)',
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 16),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      left: pw.BorderSide(color: PdfColors.grey200, width: 1),
                      right: pw.BorderSide(color: PdfColors.grey200, width: 1),
                      bottom: pw.BorderSide(color: PdfColors.grey200, width: 1),
                    ),
                  ),
                  child: pw.Center(
                    child: _buildText(
                      l10n?.attachmentFile ?? 'Attachment File',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
                    ),
                  ),
                ),
              pw.SizedBox(height: 12),
            ],
          ),
        ),
      );
    }

    return widgets;
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // Test PDF: Generate a PDF with all symbol icons showing icon, codepoint, and glyph code
  Future<Uint8List> generateTestCategoriesPDF() async {
    try {
      // Load Material Icons font
      final materialIconsFont = await loadMaterialIconsFont();

      // Get all icons info from IconHelper
      final allIconsInfo = IconHelper.getAllIconsInfo();

      // Helper function to build icon widget
      pw.Widget buildIconWidget(IconData icon, pw.Font? font) {
        if (font != null) {
          final codePoint = icon.codePoint;
          if (codePoint >= 0xe000) {
            return pw.Icon(
              pw.IconData(codePoint),
              font: font,
              size: 20,
              color: PdfColors.black,
            );
          }
        }
        // Fallback to colored circle
        return pw.Container(
          width: 20,
          height: 20,
          decoration: pw.BoxDecoration(
            color: PdfColors.grey400,
            shape: pw.BoxShape.circle,
          ),
        );
      }

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          theme: materialIconsFont != null
              ? pw.ThemeData.withFont(icons: materialIconsFont)
              : null,
          build: (pw.Context context) {
            return [
              // Header
              pw.Header(
                level: 0,
                child: pw.Text(
                  'All Symbol Icons - Icon, Codepoint, and Glyph Code',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Total Icons: ${allIconsInfo.length}',
                style: pw.TextStyle(
                  fontSize: 12,
                  color: PdfColors.grey700,
                ),
              ),
              pw.SizedBox(height: 20),

              // Icons Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FixedColumnWidth(60),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FixedColumnWidth(100),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Icon',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Glyph Code',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Codepoint',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ],
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  // Icon rows
                  ...allIconsInfo.map((iconInfo) {
                    final icon = iconInfo['icon'] as IconData;
                    final codepoint = iconInfo['codepoint'] as int;
                    final glyphCode = iconInfo['glyphCode'] as String;

                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Center(
                            child: buildIconWidget(icon, materialIconsFont),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            glyphCode,
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            codepoint.toString(),
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ];
          },
        ),
      );

      return await pdf.save();
    } catch (e) {
      throw Exception('Error generating test PDF: $e');
    }
  }

  // Share PDF file
  Future<void> sharePDFFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('File does not exist at path: $filePath');
      }

      if (Platform.isAndroid) {
        final success = await NativeShare.shareFile(filePath);
        if (!success) {
          throw Exception('Native share failed');
        }
      } else {
        final xFile = XFile(
          filePath,
          mimeType: 'application/pdf',
          name: filePath.split(Platform.pathSeparator).last,
        );

        final result = await SharePlus.instance.share(ShareParams(
          files: [xFile],
        ));

        if (result.status == ShareResultStatus.dismissed ||
            result.status == ShareResultStatus.unavailable) {
          // Handle or ignore
        }
      }
    } catch (e) {
      throw Exception('Error sharing PDF file: $e');
    }
  }

  // Export analytics to PDF
  Future<Uint8List> exportAnalyticsToPDF({
    required DateTime startDate,
    required DateTime endDate,
    String? currencySymbol,
    int decimalPlaces = 2,
    AppLocalizations? l10n,
    AppCurrency? currency,
    Set<String>? visibleSections,
    List<String>? tagUuids,
  }) async {
    try {
      // Load Material Icons and Unicode fonts
      final materialIconsFont = await loadMaterialIconsFont();
      final unicodeFont = await loadUnicodeFont();
      final hindiFont = await loadHindiFont();
      final englishFont = await loadEnglishFont();

      final pdf = await generateAnalyticsPDFDocument(
        startDate: startDate,
        endDate: endDate,
        currencySymbol: currencySymbol,
        decimalPlaces: decimalPlaces,
        materialIconsFont: materialIconsFont,
        unicodeFont: unicodeFont,
        hindiFont: hindiFont,
        englishFont: englishFont,
        l10n: l10n,
        currencyObj: currency,
        visibleSections: visibleSections,
        tagUuids: tagUuids,
      );
      return await pdf.save();
    } catch (e) {
      throw Exception('Error generating analytics PDF: $e');
    }
  }

  // Generate Analytics PDF document
  Future<pw.Document> generateAnalyticsPDFDocument({
    required DateTime startDate,
    required DateTime endDate,
    String? currencySymbol,
    int decimalPlaces = 2,
    pw.Font? materialIconsFont,
    pw.Font? unicodeFont,
    pw.Font? hindiFont,
    pw.Font? englishFont,
    AppLocalizations? l10n,
    AppCurrency? currencyObj,
    Set<String>? visibleSections,
    List<String>? tagUuids,
  }) async {
    final logoSvgString = await ExportService.loadAppReportLogoSvg();

    // Fetch all analytics data
    final financialSummary =
        await _analyticsRepository.getFinancialSummary(startDate, endDate, tagUuids: tagUuids);
    final allTimeFinancialSummary =
        await _analyticsRepository.getAllTimeFinancialSummary();
    final contactSummaries =
        await _analyticsRepository.getContactSummaries(startDate, endDate);
    final expensesByCategory =
        await _analyticsRepository.getExpensesByCategory(startDate, endDate, tagUuids: tagUuids);
    final incomeByCategory =
        await _analyticsRepository.getIncomeByCategory(startDate, endDate, tagUuids: tagUuids);
    final monthlyTrends = await _analyticsRepository.getMonthlyTrendsForRange(
        startDate, endDate,
        tagUuids: tagUuids);
    final payableReceivableTrends =
        await _analyticsRepository.getPayableReceivableTrendsForRange(startDate, endDate);
    final topContacts = await _analyticsRepository.getTopContactsByBalance(
        startDate, endDate, 10);
    final statusDistribution = await _analyticsRepository
        .getPaymentStatusDistribution(startDate, endDate);
    final tradePeriod =
        await _analyticsRepository.getTradePeriodSummary(startDate, endDate);
    final grossProfit =
        await _analyticsRepository.getGrossProfitSummary(startDate, endDate);
    final grossProfitTrends = await _analyticsRepository
        .getGrossProfitTrendsForRange(startDate, endDate);
    final tradeAging = await _analyticsRepository.getTradeAgingSnapshot();

    final accountsRepo = AccountsRepository(_database);
    final accountFlowSummaries = await accountsRepo.getAccountFlowSummaries(startDate, endDate);
    final accountsWithBalance = await accountsRepo.getAllAccountsWithBalance();

    double totalAssets = 0;
    double totalLiabilities = 0;
    for (final awb in accountsWithBalance) {
      if (awb.type.isCreditCard) {
        if (awb.balance < 0) totalLiabilities += awb.balance.abs();
      } else {
        if (awb.balance > 0) {
          totalAssets += awb.balance;
        } else {
          totalLiabilities += awb.balance.abs();
        }
      }
    }
    final netWorth = totalAssets - totalLiabilities;

    final positiveAccounts = accountsWithBalance.where((a) => a.balance > 0).toList();
    final totalPositiveBalance = positiveAccounts.fold<double>(0.0, (s, a) => s + a.balance);

    final creditCards = accountsWithBalance
        .where((a) => a.type.isCreditCard && (a.account.creditLimit ?? 0) > 0)
        .toList();
    double totalCreditLimit = 0;
    double totalOutstandingCredit = 0;
    for (final c in creditCards) {
      totalCreditLimit += c.account.creditLimit ?? 0;
      if (c.balance < 0) totalOutstandingCredit += c.balance.abs();
    }
    final overallCreditPct = totalCreditLimit > 0
        ? (totalOutstandingCredit / totalCreditLimit).clamp(0.0, 1.0)
        : 0.0;

    bool visible(String sectionName) {
      return visibleSections == null || visibleSections.contains(sectionName);
    }

    final currency = currencySymbol ?? '₹';
    String fmt(num amount) {
      if (currencyObj != null) {
        return AmountFormatter.formatWithCurrency(
            amount.toDouble(), currencyObj);
      }
      return AmountFormatter.formatWithCurrency(
          amount.toDouble(), currency, decimalPlaces);
    }

    final dateFormat = AppDateFormatter.getFormatter(_dateFormat);
    final dateTimeFormat = AppDateFormatter.getFormatter('dd MMM yyyy, HH:mm');

    String? tagNames;
    if (tagUuids != null && tagUuids.isNotEmpty) {
      final tags = await Future.value(<dynamic>[]);
      final containsNoTag = tagUuids.contains('no_tag');
      final validTagNames = tags.map((t) => t.name).toList();
      if (containsNoTag) {
        validTagNames.add(l10n?.filterWithoutTags ?? 'Without tags');
      }
      tagNames = validTagNames.join(', ');
    }

    // Helper function to convert hex color to PdfColor
    PdfColor hexToPdfColor(String hex) {
      hex = hex.replaceAll('#', '');
      if (hex.length == 6) {
        final r = int.parse(hex.substring(0, 2), radix: 16) / 255.0;
        final g = int.parse(hex.substring(2, 4), radix: 16) / 255.0;
        final b = int.parse(hex.substring(4, 6), radix: 16) / 255.0;
        return PdfColor(r, g, b);
      }
      return PdfColors.black;
    }

    // Helper function to get contact color as PdfColor
    PdfColor getContactPdfColor(String name) {
      final color = AppColors.getContactColor(name);
      return PdfColor(color.r, color.g, color.b);
    }

    // Helper function to get initials
    String getInitials(String name) {
      if (name.isEmpty) return '?';
      final parts = name.trim().split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return name[0].toUpperCase();
    }

    // Create PDF document
    final pdf = pw.Document();

    final isHindiLocale = l10n?.localeName == 'hi';
    final isUrduLocale = l10n?.localeName == 'ur' || l10n?.localeName == 'ar';
    final urduFont = await loadUrduFont();

    final baseFont = isHindiLocale
        ? (hindiFont ?? unicodeFont ?? englishFont)
        : isUrduLocale
            ? (urduFont ?? unicodeFont ?? englishFont)
            : (englishFont ?? unicodeFont);

    final boldFont = isHindiLocale
        ? (_instHindiFontBold ?? _unicodeFontBold ?? baseFont)
        : isUrduLocale
            ? (_loadedBoldFonts['ur'] ?? _unicodeFontBold ?? baseFont)
            : (_instEnglishFontBold ?? _unicodeFontBold ?? baseFont);

    // Set default theme with Unicode font and fallbacks
    final theme = pw.ThemeData.withFont(
      base: baseFont,
      bold: boldFont,
      icons: materialIconsFont,
      fontFallback: _getSafeFontFallback(
        baseFont: baseFont,
        unicodeFont: unicodeFont,
        hindiFont: hindiFont,
        englishFont: englishFont,
      ),
    );

    // Capture this for use in closure
    final self = this;

    final pageTheme = ExportService.buildAppReportPageTheme(
      theme: theme,
      logoSvg: logoSvgString,
    );

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        footer: (pw.Context context) => ExportService.buildAppReportFooter(
          context,
          l10n: l10n,
          logoSvg: logoSvgString,
        ),
        build: (pw.Context context) {
          final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

          return [
            // Safe Font Primer - guarantees no registered font has empty character list
            pw.SizedBox(
              width: 1,
              height: 1,
              child: pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  if (unicodeFont != null) pw.Text('ا', style: pw.TextStyle(font: unicodeFont, fontSize: 1, color: PdfColors.white)),
                  if (_unicodeFontBold != null) pw.Text('ا', style: pw.TextStyle(font: _unicodeFontBold, fontSize: 1, color: PdfColors.white)),
                  if (hindiFont != null) pw.Text('अ', style: pw.TextStyle(font: hindiFont, fontSize: 1, color: PdfColors.white)),
                  if (_instHindiFontBold != null) pw.Text('अ', style: pw.TextStyle(font: _instHindiFontBold, fontSize: 1, color: PdfColors.white)),
                  if (englishFont != null) pw.Text('A', style: pw.TextStyle(font: englishFont, fontSize: 1, color: PdfColors.white)),
                  if (_instEnglishFontBold != null) pw.Text('A', style: pw.TextStyle(font: _instEnglishFontBold, fontSize: 1, color: PdfColors.white)),
                ],
              ),
            ),
            // Header
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: isRtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: double.infinity,
                    alignment: isRtl
                        ? pw.Alignment.centerRight
                        : pw.Alignment.centerLeft,
                    child: _buildText(
                      l10n?.exportAnalyticsPDF ?? 'FlowKarobar Analytics Report',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor(
                            0 / 255.0, 100 / 255.0, 150 / 255.0), // Darker Cyan
                      ),
                      align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Table(
                    columnWidths: {
                      0: const pw.IntrinsicColumnWidth(),
                      1: const pw.FixedColumnWidth(5),
                      2: const pw.IntrinsicColumnWidth(),
                    },
                    children: [
                      _buildLocalizedTableRow(
                        [
                          _buildText(
                            l10n?.createdLabel('').split(':')[0] ??
                                'Generated on',
                            style: pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                          _buildText(':',
                              style: pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700)),
                          _buildText(
                            dateTimeFormat.format(DateTime.now()),
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                        ],
                        l10n: l10n,
                      ),
                      _buildLocalizedTableRow(
                        [
                          _buildText(
                            l10n?.dateRange ?? 'Date Range',
                            style: pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                          _buildText(':',
                              style: pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700)),
                          _buildText(
                            '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                        ],
                        l10n: l10n,
                      ),
                      if (tagNames != null)
                        _buildLocalizedTableRow(
                          [
                            _buildText(
                              l10n?.tags ?? 'Tags',
                              style: pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700),
                              align:
                                  isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                            ),
                            _buildText(':',
                                style: pw.TextStyle(
                                    fontSize: 10, color: PdfColors.grey700)),
                            _buildText(
                              tagNames,
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.black,
                              ),
                              align:
                                  isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                            ),
                          ],
                          l10n: l10n,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Financial Summary
            if (visible('financialSummary')) ...[
              _buildLocalizedHeader(l10n?.summary ?? 'Financial Summary',
                  level: 1, l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.payable ?? 'Payable'}',
                          fmt(financialSummary.totalPayable),
                          ExportService.getPayablePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.payable ?? 'Payable'} (${l10n?.allTime.replaceAll(':', '').trim() ?? 'All Time'})',
                          fmt(allTimeFinancialSummary.totalPayable),
                          ExportService.getPayablePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.receivable ?? 'Receivable'}',
                          fmt(financialSummary.totalReceivable),
                          ExportService.getReceivablePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.receivable ?? 'Receivable'} (${l10n?.allTime.replaceAll(':', '').trim() ?? 'All Time'})',
                          fmt(allTimeFinancialSummary.totalReceivable),
                          ExportService.getReceivablePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.expense ?? 'Expenses'}',
                          fmt(financialSummary.totalExpense),
                          ExportService.getExpensePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.expense ?? 'Expenses'} (${l10n?.allTime.replaceAll(':', '').trim() ?? 'All Time'})',
                          fmt(allTimeFinancialSummary.totalExpense),
                          ExportService.getExpensePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.income ?? 'Income'}',
                          fmt(financialSummary.totalIncome),
                          ExportService.getIncomePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.income ?? 'Income'} (${l10n?.allTime.replaceAll(':', '').trim() ?? 'All Time'})',
                          fmt(allTimeFinancialSummary.totalIncome),
                          ExportService.getIncomePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.netCash ?? 'Net Cash'}',
                          fmt(financialSummary.netBalance),
                          financialSummary.netBalance == 0
                              ? PdfColors.black
                              : financialSummary.netBalance >= 0
                                  ? ExportService.getIncomePdfColor()
                                  : ExportService.getExpensePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.netCash ?? 'Net Cash'} (${l10n?.allTime.replaceAll(':', '').trim() ?? 'All Time'})',
                          fmt(allTimeFinancialSummary.netBalance),
                          allTimeFinancialSummary.netBalance == 0
                              ? PdfColors.black
                              : allTimeFinancialSummary.netBalance >= 0
                                  ? ExportService.getIncomePdfColor()
                                  : ExportService.getExpensePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          '${l10n?.netBalance ?? 'Net Balance'}',
                          fmt(financialSummary.totalReceivable -
                              financialSummary.totalPayable),
                          (financialSummary.totalReceivable -
                                      financialSummary.totalPayable) >=
                                  0
                              ? ExportService.getReceivablePdfColor()
                              : ExportService.getPayablePdfColor(),
                          l10n),
                      _buildTableCell(
                          '${l10n?.netBalance ?? 'Net Balance'} (${l10n?.allTime.replaceAll(':', '').trim() ?? 'All Time'})',
                          fmt(allTimeFinancialSummary.totalReceivable -
                              allTimeFinancialSummary.totalPayable),
                          (allTimeFinancialSummary.totalReceivable -
                                      allTimeFinancialSummary.totalPayable) >=
                                  0
                              ? ExportService.getReceivablePdfColor()
                              : ExportService.getPayablePdfColor(),
                          l10n),
                    ],
                    l10n: l10n,
                  ),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            // Contact Summaries
            if (visible('contactSummaries') && contactSummaries.isNotEmpty) ...[
              _buildLocalizedHeader(l10n?.contacts ?? 'Contact Summaries',
                  level: 1, l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FixedColumnWidth(100),
                  2: const pw.FixedColumnWidth(100),
                  3: const pw.FixedColumnWidth(100),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.contact ?? 'Contact',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.payable ?? 'Total Payable',
                          l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.receivable ?? 'Total Receivable',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.balanceLabel ?? 'Balance',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...contactSummaries.map((summary) {
                    final contactName = summary.contact?.name ?? 'Unknown';
                    final contactColor =
                        getContactPdfColor(contactName);
                    final balanceColor = summary.balance == 0
                        ? PdfColors.black
                        : summary.balance >= 0
                            ? ExportService.getReceivablePdfColor()
                            : ExportService.getPayablePdfColor();
                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: pw.Row(
                              mainAxisAlignment: isRtl
                                  ? pw.MainAxisAlignment.end
                                  : pw.MainAxisAlignment.start,
                              children: isRtl
                                  ? [
                                      pw.Expanded(
                                        child: _buildText(
                                          contactName,
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                          align: isRtl
                                              ? pw.TextAlign.right
                                              : pw.TextAlign.left,
                                        ),
                                      ),
                                      pw.SizedBox(width: 4),
                                      pw.Container(
                                        width: 12,
                                        height: 12,
                                        decoration: pw.BoxDecoration(
                                          color: contactColor,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        child: pw.Center(
                                          child: pw.Text(
                                            getInitials(contactName),
                                            style: pw.TextStyle(
                                                fontSize: 6,
                                                color: PdfColors.white),
                                          ),
                                        ),
                                      ),
                                    ]
                                  : [
                                      pw.Container(
                                        width: 12,
                                        height: 12,
                                        decoration: pw.BoxDecoration(
                                          color: contactColor,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        child: pw.Center(
                                          child: pw.Text(
                                            getInitials(contactName),
                                            style: pw.TextStyle(
                                                fontSize: 6,
                                                color: PdfColors.white),
                                          ),
                                        ),
                                      ),
                                      pw.SizedBox(width: 4),
                                      pw.Expanded(
                                        child: _buildText(
                                          contactName,
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                          align: isRtl
                                              ? pw.TextAlign.right
                                              : pw.TextAlign.left,
                                        ),
                                      ),
                                    ],
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(summary.totalPayable),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color: ExportService.getPayablePdfColor()),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(summary.totalReceivable),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color:
                                        ExportService.getReceivablePdfColor()),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(summary.balance.abs()),
                                style: pw.TextStyle(
                                    fontSize: 9, color: balanceColor),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            // Expenses by Category
            if (visible('expensesByCategory') && expensesByCategory.isNotEmpty) ...[
              _buildLocalizedHeader(
                  l10n?.expensesByCategory ?? 'Expenses by Category',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              // Visual chart representation
              self._buildVisualCategoryChart(expensesByCategory, currency,
                  hexToPdfColor, ExportService.getExpensePdfColor(),
                  self: self, l10n: l10n),
              pw.SizedBox(height: 10),
              // Data table
              self._buildCategoryTable(
                  expensesByCategory,
                  currency,
                  decimalPlaces,
                  hexToPdfColor,
                  materialIconsFont,
                  ExportService.getExpensePdfColor(),
                  self: self,
                  l10n: l10n,
                  currencyObj: currencyObj),
              pw.SizedBox(height: 30),
            ],

            // Income by Category
            if (visible('incomeByCategory') && incomeByCategory.isNotEmpty) ...[
              _buildLocalizedHeader(
                  l10n?.incomeByCategory ?? 'Income by Category',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              // Visual chart representation
              self._buildVisualCategoryChart(incomeByCategory, currency,
                  hexToPdfColor, ExportService.getIncomePdfColor(),
                  self: self, l10n: l10n),
              pw.SizedBox(height: 10),
              // Data table
              self._buildCategoryTable(
                  incomeByCategory,
                  currency,
                  decimalPlaces,
                  hexToPdfColor,
                  materialIconsFont,
                  ExportService.getIncomePdfColor(),
                  self: self,
                  l10n: l10n,
                  currencyObj: currencyObj),
              pw.SizedBox(height: 30),
            ],

            // Net Worth
            if (visible('netWorth') && accountsWithBalance.isNotEmpty) ...[
              _buildLocalizedHeader(l10n?.netWorth ?? 'Net Worth', level: 1, l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: netWorth >= 0 ? const PdfColor(0.9, 0.96, 0.9) : const PdfColor(0.98, 0.9, 0.9),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Column(
                  crossAxisAlignment: isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                  children: [
                    _buildText(
                      l10n?.netWorth ?? 'Net Worth',
                      style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    pw.SizedBox(height: 4),
                    _buildText(
                      fmt(netWorth),
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: netWorth >= 0 ? PdfColors.green800 : PdfColors.red800,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _buildLocalizedTableRow([
                    _buildTableCell(l10n?.totalAssets ?? 'Total Assets', fmt(totalAssets), PdfColors.green800, l10n),
                    _buildTableCell(l10n?.totalLiabilities ?? 'Total Liabilities', fmt(totalLiabilities), PdfColors.red800, l10n),
                  ], l10n: l10n),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            // Balance Distribution
            if (visible('balanceDistribution')) ...[
              _buildLocalizedHeader(l10n?.balanceDistribution ?? 'Balance Distribution', level: 1, l10n: l10n),
              pw.SizedBox(height: 10),
              if (positiveAccounts.isNotEmpty) ...[
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                    children: [
                      ...positiveAccounts.map((awb) {
                        final pct = totalPositiveBalance > 0 ? (awb.balance / totalPositiveBalance) : 0.0;
                        final accColor = awb.account.color != null ? hexToPdfColor(awb.account.color!) : PdfColors.cyan800;
                        return pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 6),
                          child: pw.Column(
                            crossAxisAlignment: isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                            children: [
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Row(
                                    children: [
                                      pw.SizedBox(
                                        width: 12,
                                        height: 12,
                                        child: self._buildCategoryIcon(awb.account.icon, accColor, materialIconsFont, l10n: l10n),
                                      ),
                                      pw.SizedBox(width: 4),
                                      _buildText(awb.account.name, style: const pw.TextStyle(fontSize: 8)),
                                    ],
                                  ),
                                  _buildText('${(pct * 100).toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 8, color: accColor)),
                                ],
                              ),
                              pw.SizedBox(height: 2),
                              pw.Container(
                                height: 8,
                                decoration: pw.BoxDecoration(
                                  color: PdfColors.grey200,
                                  borderRadius: pw.BorderRadius.circular(4),
                                ),
                                child: pw.Stack(
                                  alignment: isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
                                  children: [
                                    pw.Container(
                                      width: 200.0 * pct,
                                      height: 8,
                                      decoration: pw.BoxDecoration(
                                        color: accColor,
                                        borderRadius: pw.BorderRadius.circular(4),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(3),
                    1: const pw.FixedColumnWidth(80),
                    2: const pw.FixedColumnWidth(100),
                  },
                  children: [
                    _buildLocalizedTableRow(
                      [
                        _buildTableHeaderCell(l10n?.account ?? 'Account'),
                        _buildTableHeaderCell(l10n?.percentage ?? 'Percentage'),
                        _buildTableHeaderCell(l10n?.amount ?? 'Amount'),
                      ],
                      l10n: l10n,
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    ),
                    ...positiveAccounts.map((awb) {
                      final pct = totalPositiveBalance > 0 ? (awb.balance / totalPositiveBalance) * 100 : 0.0;
                      final accColor = awb.account.color != null ? hexToPdfColor(awb.account.color!) : PdfColors.cyan800;
                      return _buildLocalizedTableRow(
                        [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: pw.Row(
                              children: [
                                pw.SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: self._buildCategoryIcon(awb.account.icon, accColor, materialIconsFont, l10n: l10n),
                                ),
                                pw.SizedBox(width: 4),
                                _buildText(awb.account.name, style: const pw.TextStyle(fontSize: 9)),
                              ],
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: _buildText('${pct.toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 9, color: accColor)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: _buildText(fmt(awb.balance), style: pw.TextStyle(fontSize: 9, color: accColor)),
                          ),
                        ],
                        l10n: l10n,
                      );
                    }),
                  ],
                ),
              ] else ...[
                _buildText(l10n?.noAccountActivity ?? 'No account activity in this period', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
              ],
              pw.SizedBox(height: 30),
            ],

            // Monthly Trends
            if (visible('incomeVsExpenseTrend') && monthlyTrends.isNotEmpty) ...[
              _buildLocalizedHeader(
                  l10n?.incomeVsExpenseTrend ?? 'Income vs Expense Trend',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              // Visual bar chart representation
              self._buildVisualBarChart(monthlyTrends, currency, decimalPlaces,
                  self: self, l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FixedColumnWidth(120),
                  2: const pw.FixedColumnWidth(120),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.month ?? 'Month', l10n: l10n),
                      _buildTableHeaderCell(l10n?.income ?? 'Income',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.expense ?? 'Expense',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...monthlyTrends.map((trend) {
                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(
                                _getLocalizedMonth(trend.month, l10n),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(trend.income),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color: ExportService.getIncomePdfColor()),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(trend.expense),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color: ExportService.getExpensePdfColor()),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            // Payable/Receivable Trends
            if (visible('payablesVsReceivablesTrend') && payableReceivableTrends.isNotEmpty) ...[
              _buildLocalizedHeader(
                  l10n?.payablesVsReceivablesTrend ??
                      'Payables vs Receivables Trend',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              // Visual bar chart representation
              self._buildVisualPayableReceivableChart(
                  payableReceivableTrends, currency, decimalPlaces,
                  self: self, l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FixedColumnWidth(120),
                  2: const pw.FixedColumnWidth(120),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.month ?? 'Month', l10n: l10n),
                      _buildTableHeaderCell(l10n?.payable ?? 'Payable',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.receivable ?? 'Receivable',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...payableReceivableTrends.map((trend) {
                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(
                                _getLocalizedMonth(trend.month, l10n),
                                style: const pw.TextStyle(fontSize: 9),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(trend.totalPayable),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color: ExportService.getPayablePdfColor()),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(trend.totalReceivable),
                                style: pw.TextStyle(
                                    fontSize: 9,
                                    color:
                                        ExportService.getReceivablePdfColor()),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            // Top Contacts by Balance
            if (visible('topContacts') && topContacts.isNotEmpty) ...[
              _buildLocalizedHeader(l10n?.contacts ?? 'Top Contacts by Balance',
                  level: 1, l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FixedColumnWidth(120),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.contact ?? 'Contact',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.balanceLabel ?? 'Balance',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...topContacts.map((contact) {
                    final contactName = contact.contact?.name ?? 'Unknown';
                    final contactColor =
                        getContactPdfColor(contactName);
                    final balanceColor = contact.balance == 0
                        ? PdfColors.black
                        : contact.balance >= 0
                            ? ExportService.getReceivablePdfColor()
                            : ExportService.getPayablePdfColor();
                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: pw.Row(
                              mainAxisAlignment: isRtl
                                  ? pw.MainAxisAlignment.end
                                  : pw.MainAxisAlignment.start,
                              children: isRtl
                                  ? [
                                      pw.Expanded(
                                        child: _buildText(
                                          contactName,
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                          align: isRtl
                                              ? pw.TextAlign.right
                                              : pw.TextAlign.left,
                                        ),
                                      ),
                                      pw.SizedBox(width: 4),
                                      pw.Container(
                                        width: 12,
                                        height: 12,
                                        decoration: pw.BoxDecoration(
                                          color: contactColor,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        child: pw.Center(
                                          child: pw.Text(
                                            getInitials(contactName),
                                            style: pw.TextStyle(
                                                fontSize: 6,
                                                color: PdfColors.white),
                                          ),
                                        ),
                                      ),
                                    ]
                                  : [
                                      pw.Container(
                                        width: 12,
                                        height: 12,
                                        decoration: pw.BoxDecoration(
                                          color: contactColor,
                                          shape: pw.BoxShape.circle,
                                        ),
                                        child: pw.Center(
                                          child: pw.Text(
                                            getInitials(contactName),
                                            style: pw.TextStyle(
                                                fontSize: 6,
                                                color: PdfColors.white),
                                          ),
                                        ),
                                      ),
                                      pw.SizedBox(width: 4),
                                      pw.Expanded(
                                        child: _buildText(
                                          contactName,
                                          style:
                                              const pw.TextStyle(fontSize: 9),
                                          align: isRtl
                                              ? pw.TextAlign.right
                                              : pw.TextAlign.left,
                                        ),
                                      ),
                                    ],
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(fmt(contact.balance.abs()),
                                style: pw.TextStyle(
                                    fontSize: 9, color: balanceColor),
                                align: isRtl
                                    ? pw.TextAlign.right
                                    : pw.TextAlign.left),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            // Payment Status Distribution
            if (visible('paymentStatus')) ...[
              _buildLocalizedHeader(
                  l10n?.paymentStatusDistribution ??
                      'Payment Status Distribution',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FixedColumnWidth(120),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.status ?? 'Status'),
                      _buildTableHeaderCell(l10n?.amount ?? 'Amount'),
                    ],
                    l10n: l10n,
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  if (statusDistribution.pendingPayables > 0)
                    _buildStatusRow(
                        '${l10n?.purchases ?? 'Purchases'} - ${l10n?.unpaid ?? 'Unpaid'}',
                        statusDistribution.pendingPayables,
                        Colors.orange,
                        currency,
                        decimalPlaces,
                        l10n: l10n,
                        currencyObj: currencyObj),
                  if (statusDistribution.partialPayables > 0)
                    _buildStatusRow(
                        '${l10n?.purchases ?? 'Purchases'} - ${l10n?.partiallyPaid ?? 'Partially Paid'}',
                        statusDistribution.partialPayables,
                        Colors.orange,
                        currency,
                        decimalPlaces,
                        l10n: l10n,
                        currencyObj: currencyObj),
                  if (statusDistribution.paidPayables > 0)
                    _buildStatusRow(
                        '${l10n?.purchases ?? 'Purchases'} - ${l10n?.statusPaid ?? 'Paid'}',
                        statusDistribution.paidPayables,
                        Colors.green,
                        currency,
                        decimalPlaces,
                        l10n: l10n,
                        currencyObj: currencyObj),
                  if (statusDistribution.pendingReceivables > 0)
                    _buildStatusRow(
                        '${l10n?.sales ?? 'Sales'} - ${l10n?.unpaid ?? 'Unpaid'}',
                        statusDistribution.pendingReceivables,
                        Colors.orange,
                        currency,
                        decimalPlaces,
                        l10n: l10n,
                        currencyObj: currencyObj),
                  if (statusDistribution.partialReceivables > 0)
                    _buildStatusRow(
                        '${l10n?.sales ?? 'Sales'} - ${l10n?.partiallyPaid ?? 'Partially Paid'}',
                        statusDistribution.partialReceivables,
                        Colors.orange,
                        currency,
                        decimalPlaces,
                        l10n: l10n,
                        currencyObj: currencyObj),
                  if (statusDistribution.receivedReceivables > 0)
                    _buildStatusRow(
                        '${l10n?.sales ?? 'Sales'} - ${l10n?.statusPaid ?? 'Paid'}',
                        statusDistribution.receivedReceivables,
                        Colors.green,
                        currency,
                        decimalPlaces,
                        l10n: l10n,
                        currencyObj: currencyObj),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            if (visible('salesPurchases') &&
                (tradePeriod.salesCount > 0 || tradePeriod.purchasesCount > 0)) ...[
              _buildLocalizedHeader(
                  l10n?.salesAndPurchases ?? 'Sales and Purchases',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.month ?? 'Month', l10n: l10n),
                      _buildTableHeaderCell(l10n?.billed ?? 'Billed', l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.txRelatedCollection ?? 'Collected',
                          l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.collectionRate ?? 'Collection',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...payableReceivableTrends.map((trend) {
                    final billed = trend.totalReceivable;
                    final collected = trend.receivedReceivable;
                    final pct = billed <= 0
                        ? '0%'
                        : '${((collected / billed) * 100).toStringAsFixed(0)}%';
                    return _buildLocalizedTableRow(
                      [
                        _analyticsPdfAmountCell(
                            _getLocalizedMonth(trend.month, l10n),
                            l10n: l10n),
                        _analyticsPdfAmountCell(fmt(billed),
                            color: ExportService.getReceivablePdfColor(),
                            l10n: l10n),
                        _analyticsPdfAmountCell(fmt(collected),
                            color: ExportService.getIncomePdfColor(),
                            l10n: l10n),
                        _analyticsPdfAmountCell(pct, l10n: l10n),
                      ],
                      l10n: l10n,
                    );
                  }),
                  _buildLocalizedTableRow(
                    [
                      _analyticsPdfAmountCell(l10n?.sales ?? 'Sales', l10n: l10n),
                      _analyticsPdfAmountCell(fmt(tradePeriod.salesBilled),
                          color: ExportService.getReceivablePdfColor(),
                          l10n: l10n),
                      _analyticsPdfAmountCell(fmt(tradePeriod.salesCollected),
                          color: ExportService.getIncomePdfColor(), l10n: l10n),
                      _analyticsPdfAmountCell(
                          tradePeriod.salesBilled <= 0
                              ? '0%'
                              : '${((tradePeriod.salesCollected / tradePeriod.salesBilled) * 100).toStringAsFixed(0)}%',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                  ),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.month ?? 'Month', l10n: l10n),
                      _buildTableHeaderCell(l10n?.billed ?? 'Billed', l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.txRelatedPayment ?? 'Payment',
                          l10n: l10n),
                      _buildTableHeaderCell(l10n?.paymentRate ?? 'Payment',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...payableReceivableTrends.map((trend) {
                    final billed = trend.totalPayable;
                    final paid = trend.paidPayable;
                    final pct = billed <= 0
                        ? '0%'
                        : '${((paid / billed) * 100).toStringAsFixed(0)}%';
                    return _buildLocalizedTableRow(
                      [
                        _analyticsPdfAmountCell(
                            _getLocalizedMonth(trend.month, l10n),
                            l10n: l10n),
                        _analyticsPdfAmountCell(fmt(billed),
                            color: ExportService.getPayablePdfColor(),
                            l10n: l10n),
                        _analyticsPdfAmountCell(fmt(paid),
                            color: ExportService.getExpensePdfColor(),
                            l10n: l10n),
                        _analyticsPdfAmountCell(pct, l10n: l10n),
                      ],
                      l10n: l10n,
                    );
                  }),
                  _buildLocalizedTableRow(
                    [
                      _analyticsPdfAmountCell(l10n?.purchases ?? 'Purchases',
                          l10n: l10n),
                      _analyticsPdfAmountCell(fmt(tradePeriod.purchasesBilled),
                          color: ExportService.getPayablePdfColor(), l10n: l10n),
                      _analyticsPdfAmountCell(fmt(tradePeriod.purchasesPaid),
                          color: ExportService.getExpensePdfColor(), l10n: l10n),
                      _analyticsPdfAmountCell(
                          tradePeriod.purchasesBilled <= 0
                              ? '0%'
                              : '${((tradePeriod.purchasesPaid / tradePeriod.purchasesBilled) * 100).toStringAsFixed(0)}%',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                  ),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            if (visible('grossProfit') && !grossProfit.isEmpty) ...[
              _buildLocalizedHeader(
                  l10n?.categoryGrossProfit ?? 'Gross profit',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(l10n?.periodRevenue ?? 'Revenue',
                          fmt(grossProfit.revenue),
                          ExportService.getIncomePdfColor(), l10n),
                      _buildTableCell(l10n?.periodCogs ?? 'COGS',
                          fmt(grossProfit.cogs),
                          ExportService.getExpensePdfColor(), l10n),
                    ],
                    l10n: l10n,
                  ),
                  _buildLocalizedTableRow(
                    [
                      _buildTableCell(
                          grossProfit.grossProfit >= 0
                              ? (l10n?.categoryGrossProfit ?? 'Gross profit')
                              : (l10n?.categoryGrossLoss ?? 'Gross loss'),
                          fmt(grossProfit.grossProfit.abs()),
                          grossProfit.grossProfit >= 0
                              ? ExportService.getIncomePdfColor()
                              : ExportService.getExpensePdfColor(),
                          l10n),
                      _buildTableCell('', '', PdfColors.black, l10n),
                    ],
                    l10n: l10n,
                  ),
                ],
              ),
              if (grossProfit.byCategory.isNotEmpty) ...[
                pw.SizedBox(height: 10),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    _buildLocalizedTableRow(
                      [
                        _buildTableHeaderCell(l10n?.category ?? 'Category',
                            l10n: l10n),
                        _buildTableHeaderCell(
                            l10n?.categoryGrossProfit ?? 'Gross profit',
                            l10n: l10n),
                      ],
                      l10n: l10n,
                      decoration:
                          const pw.BoxDecoration(color: PdfColors.grey200),
                    ),
                    ...grossProfit.byCategory.map((row) {
                      final name = row.isUncategorized
                          ? (l10n?.uncategorized ?? 'Uncategorized')
                          : row.name;
                      return _buildLocalizedTableRow(
                        [
                          _analyticsPdfAmountCell(name, l10n: l10n),
                          _analyticsPdfAmountCell(fmt(row.period.grossProfit),
                              color: row.period.grossProfit >= 0
                                  ? ExportService.getIncomePdfColor()
                                  : ExportService.getExpensePdfColor(),
                              l10n: l10n),
                        ],
                        l10n: l10n,
                      );
                    }),
                  ],
                ),
              ],
              pw.SizedBox(height: 30),
            ],

            if (visible('grossProfitTrend') &&
                grossProfitTrends.any((t) => t.revenue != 0 || t.cogs != 0)) ...[
              _buildLocalizedHeader(
                  l10n?.grossProfitTrend ?? 'Revenue vs Cost Trend',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.month ?? 'Month', l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.periodRevenue ?? 'Revenue',
                          l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.periodCogs ?? 'Cost of goods',
                          l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.categoryGrossProfit ?? 'Gross profit',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...grossProfitTrends.map((trend) {
                    final profit = trend.grossProfit;
                    return _buildLocalizedTableRow(
                      [
                        _analyticsPdfAmountCell(
                            _getLocalizedMonth(trend.month, l10n),
                            l10n: l10n),
                        _analyticsPdfAmountCell(fmt(trend.revenue),
                            color: ExportService.getIncomePdfColor(),
                            l10n: l10n),
                        _analyticsPdfAmountCell(fmt(trend.cogs),
                            color: ExportService.getExpensePdfColor(),
                            l10n: l10n),
                        _analyticsPdfAmountCell(fmt(profit),
                            color: profit >= 0
                                ? ExportService.getIncomePdfColor()
                                : PdfColors.red700,
                            l10n: l10n),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            if (visible('tradeAging') && !tradeAging.isEmpty) ...[
              _buildLocalizedHeader(l10n?.tradeAging ?? 'Trade aging',
                  level: 1, l10n: l10n),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.aging ?? 'Aging', l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.receivableAging ?? 'Receivable aging',
                          l10n: l10n),
                      _buildTableHeaderCell(
                          l10n?.payableAging ?? 'Payable aging',
                          l10n: l10n),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  for (final bucket in AgingBucket.values)
                    _buildLocalizedTableRow(
                      [
                        _analyticsPdfAmountCell(_agingBucketLabel(bucket, l10n),
                            l10n: l10n),
                        _analyticsPdfAmountCell(
                            fmt(tradeAging.receivable.amountFor(bucket)),
                            color: ExportService.getReceivablePdfColor(),
                            l10n: l10n),
                        _analyticsPdfAmountCell(
                            fmt(tradeAging.payable.amountFor(bucket)),
                            color: ExportService.getPayablePdfColor(),
                            l10n: l10n),
                      ],
                      l10n: l10n,
                    ),
                ],
              ),
              pw.SizedBox(height: 30),
            ],

            if (visible('accountFlowSummary') && accountFlowSummaries.isNotEmpty) ...[
              pw.SizedBox(height: 30),
              _buildLocalizedHeader(
                  l10n?.accountFlowSummary ?? 'Account Cashflow',
                  level: 1,
                  l10n: l10n),
              pw.SizedBox(height: 10),
              ...accountFlowSummaries.map((summary) {
                final accountNamesMap = {for (final s in accountFlowSummaries) s.account.uuid: s.account.name};
                final accColor = summary.account.color != null ? hexToPdfColor(summary.account.color!) : PdfColors.cyan800;

                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 15),
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Header with account name
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Row(
                            children: [
                              pw.SizedBox(
                                width: 14,
                                height: 14,
                                child: self._buildCategoryIcon(
                                  summary.account.icon,
                                  accColor,
                                  materialIconsFont,
                                  l10n: l10n,
                                ),
                              ),
                              pw.SizedBox(width: 6),
                              _buildText(
                                summary.account.name,
                                style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 12,
                                  color: accColor,
                                ),
                              ),
                            ],
                          ),
                          _buildText(
                            '${l10n?.netFlow ?? "Net Flow"}: ${summary.netFlow >= 0 ? "+" : ""}${fmt(summary.netFlow)}',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 11,
                              color: summary.netFlow >= 0
                                  ? const PdfColor(0 / 255.0, 150 / 255.0, 0 / 255.0) // Green
                                  : const PdfColor(200 / 255.0, 0 / 255.0, 0 / 255.0), // Red
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Divider(color: PdfColors.grey300, thickness: 0.5),
                      pw.SizedBox(height: 6),

                      // Opening / Closing
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          _buildText(
                            '${l10n?.openingBalanceLabel ?? "Opening"}: ${fmt(summary.openingBalance)}',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                          ),
                          _buildText(
                            '${l10n?.closingBalanceLabel ?? "Closing"}: ${fmt(summary.closingBalance)}',
                            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 10),

                      // Inflow Table
                      pw.Table(
                        border: pw.TableBorder.all(color: PdfColors.grey200, width: 0.5),
                        children: [
                          _buildLocalizedTableRow(
                            [
                              _buildTableHeaderCell(l10n?.inflow ?? "Inflow", value: fmt(summary.totalInflow), l10n: l10n),
                            ],
                            l10n: l10n,
                            decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                          ),
                          if (summary.totalIncome > 0)
                            _buildLocalizedTableRow(
                              [
                                _buildTableCell(l10n?.income ?? 'Income', fmt(summary.totalIncome), PdfColors.green800, l10n),
                              ],
                              l10n: l10n,
                            ),
                          ...summary.transfersInBreakdown.entries.map((entry) {
                            final otherAccName = accountNamesMap[entry.key] ?? l10n?.unknownAccount ?? 'Other Account';
                            return _buildLocalizedTableRow(
                              [
                                _buildTableCell(l10n?.transferFromAnalytics(otherAccName) ?? 'From $otherAccName', fmt(entry.value), null, l10n),
                              ],
                              l10n: l10n,
                            );
                          }),
                        ],
                      ),
                      pw.SizedBox(height: 8),

                      // Outflow Table
                      pw.Table(
                        border: pw.TableBorder.all(color: PdfColors.grey200, width: 0.5),
                        children: [
                          _buildLocalizedTableRow(
                            [
                              _buildTableHeaderCell(l10n?.outflow ?? "Outflow", value: fmt(summary.totalOutflow), l10n: l10n),
                            ],
                            l10n: l10n,
                            decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                          ),
                          if (summary.totalExpense > 0)
                            _buildLocalizedTableRow(
                              [
                                _buildTableCell(l10n?.expenses ?? 'Expense', fmt(summary.totalExpense), PdfColors.red800, l10n),
                              ],
                              l10n: l10n,
                            ),
                          ...summary.transfersOutBreakdown.entries.map((entry) {
                            final otherAccName = accountNamesMap[entry.key] ?? l10n?.unknownAccount ?? 'Other Account';
                            return _buildLocalizedTableRow(
                              [
                                _buildTableCell(l10n?.transferToAnalytics(otherAccName) ?? 'To $otherAccName', fmt(entry.value), null, l10n),
                              ],
                              l10n: l10n,
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],

            // Credit Utilisation
            if (visible('creditUtilisation')) ...[
              _buildLocalizedHeader(l10n?.creditUtilisation ?? 'Credit Utilisation', level: 1, l10n: l10n),
              pw.SizedBox(height: 10),
              if (creditCards.isNotEmpty) ...[
                // Overall utilization summary
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                    border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          _buildText(l10n?.creditUsedOf(fmt(totalOutstandingCredit), fmt(totalCreditLimit)) ?? '${fmt(totalOutstandingCredit)} used of ${fmt(totalCreditLimit)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                          _buildText('${(overallCreditPct * 100).toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: overallCreditPct > 0.8 ? PdfColors.red800 : PdfColors.green800)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Container(
                        height: 8,
                        decoration: pw.BoxDecoration(
                          color: PdfColors.grey300,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Stack(
                          alignment: isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
                          children: [
                            pw.Container(
                              width: 200.0 * overallCreditPct,
                              height: 8,
                              decoration: pw.BoxDecoration(
                                color: overallCreditPct > 0.8 ? PdfColors.red800 : PdfColors.green800,
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                // Card breakdown
                ...creditCards.map((awb) {
                  final limit = awb.account.creditLimit ?? 0;
                  final outstanding = awb.balance < 0 ? awb.balance.abs() : 0.0;
                  final pct = limit > 0 ? (outstanding / limit).clamp(0.0, 1.0) : 0.0;
                  final accColor = awb.account.color != null ? hexToPdfColor(awb.account.color!) : PdfColors.red800;

                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Column(
                      crossAxisAlignment: isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Row(
                              children: [
                                pw.SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: self._buildCategoryIcon(awb.account.icon, accColor, materialIconsFont, l10n: l10n),
                                ),
                                pw.SizedBox(width: 4),
                                _buildText(awb.account.name, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                              ],
                            ),
                            _buildText('${fmt(outstanding)} / ${fmt(limit)} (${(pct * 100).toStringAsFixed(1)}%)', style: pw.TextStyle(fontSize: 8, color: accColor)),
                          ],
                        ),
                        pw.SizedBox(height: 2),
                        pw.Container(
                          height: 6,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius: pw.BorderRadius.circular(3),
                          ),
                          child: pw.Stack(
                            alignment: isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
                            children: [
                              pw.Container(
                                width: 200.0 * pct,
                                height: 6,
                                decoration: pw.BoxDecoration(
                                  color: pct > 0.8 ? PdfColors.red800 : accColor,
                                  borderRadius: pw.BorderRadius.circular(3),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ] else ...[
                _buildText(l10n?.noAccountActivity ?? 'No credit card activity in this period', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
              ],
              pw.SizedBox(height: 30),
            ],
          ];
        },
      ),
    );

    return pdf;
  }

  Future<pw.Document> generateAccountStatementPDF({
    required String accountName,
    required DateTime startDate,
    required DateTime endDate,
    required List<StatementEntry> entries,
    required AppCurrency currency,
    AppLocalizations? l10n,
  }) async {
    final logoSvgString = await ExportService.loadAppReportLogoSvg();

    final unicodeFont = await loadUnicodeFont();
    final hindiFont = await loadHindiFont();
    final englishFont = await loadEnglishFont();

    final isHindiLocale = l10n?.localeName == 'hi';
    final isUrduLocale = l10n?.localeName == 'ur' || l10n?.localeName == 'ar';
    final urduFont = await loadUrduFont();

    final baseFont = isHindiLocale
        ? (hindiFont ?? unicodeFont ?? englishFont)
        : isUrduLocale
            ? (urduFont ?? unicodeFont ?? englishFont)
            : (englishFont ?? unicodeFont);

    final boldFont = isHindiLocale
        ? (_instHindiFontBold ?? _unicodeFontBold ?? baseFont)
        : isUrduLocale
            ? (_loadedBoldFonts['ur'] ?? _unicodeFontBold ?? baseFont)
            : (_instEnglishFontBold ?? _unicodeFontBold ?? baseFont);

    final theme = pw.ThemeData.withFont(
      base: baseFont,
      bold: boldFont,
      fontFallback: _getSafeFontFallback(
        baseFont: baseFont,
        unicodeFont: unicodeFont,
        hindiFont: hindiFont,
        englishFont: englishFont,
      ),
    );

    final pageTheme = ExportService.buildAppReportPageTheme(
      theme: theme,
      logoSvg: logoSvgString,
    );

    final pdf = pw.Document();

    // Calculate Summary Values
    double totalCredits = 0.0;
    double totalDebits = 0.0;
    double startingBalance = 0.0;
    double endingBalance = 0.0;

    if (entries.isNotEmpty) {
      final lastEntry = entries.first;
      final firstEntry = entries.last;

      for (final entry in entries) {
        if (entry.entryType == StatementEntryType.credit) {
          totalCredits += entry.amount;
        } else {
          totalDebits += entry.amount;
        }
      }

      endingBalance = lastEntry.runningBalance;
      final firstIsExpense = firstEntry.entryType == StatementEntryType.debit;
      startingBalance = firstEntry.runningBalance -
          (firstIsExpense ? -firstEntry.amount : firstEntry.amount);
    }

    final dateFormat = AppDateFormatter.getFormatter(_dateFormat);
    final dateTimeFormat = AppDateFormatter.getFormatter('dd MMM yyyy, HH:mm');

    String fmt(num amount) {
      return AmountFormatter.formatWithCurrency(amount.toDouble(), currency);
    }

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        footer: (pw.Context context) => ExportService.buildAppReportFooter(
          context,
          l10n: l10n,
          logoSvg: logoSvgString,
        ),
        build: (pw.Context context) {
          final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

          return [
            // Safe Font Primer - guarantees no registered font has empty character list
            pw.SizedBox(
              width: 1,
              height: 1,
              child: pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  if (unicodeFont != null) pw.Text('ا', style: pw.TextStyle(font: unicodeFont, fontSize: 1, color: PdfColors.white)),
                  if (_unicodeFontBold != null) pw.Text('ا', style: pw.TextStyle(font: _unicodeFontBold, fontSize: 1, color: PdfColors.white)),
                  if (hindiFont != null) pw.Text('अ', style: pw.TextStyle(font: hindiFont, fontSize: 1, color: PdfColors.white)),
                  if (_instHindiFontBold != null) pw.Text('अ', style: pw.TextStyle(font: _instHindiFontBold, fontSize: 1, color: PdfColors.white)),
                  if (englishFont != null) pw.Text('A', style: pw.TextStyle(font: englishFont, fontSize: 1, color: PdfColors.white)),
                  if (_instEnglishFontBold != null) pw.Text('A', style: pw.TextStyle(font: _instEnglishFontBold, fontSize: 1, color: PdfColors.white)),
                ],
              ),
            ),
            // Header
            pw.Header(
              level: 0,
              child: pw.Column(
                crossAxisAlignment: isRtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: double.infinity,
                    alignment: isRtl
                        ? pw.Alignment.centerRight
                        : pw.Alignment.centerLeft,
                    child: _buildText(
                      l10n?.accountStatement ?? 'Account Statement',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color:
                            const PdfColor(0 / 255.0, 100 / 255.0, 150 / 255.0),
                      ),
                      align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Table(
                    columnWidths: {
                      0: const pw.IntrinsicColumnWidth(),
                      1: const pw.FixedColumnWidth(5),
                      2: const pw.IntrinsicColumnWidth(),
                    },
                    children: [
                      _buildLocalizedTableRow(
                        [
                          _buildText(
                            l10n?.account ?? 'Account',
                            style: pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                          _buildText(':',
                              style: pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700)),
                          _buildText(
                            accountName,
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                        ],
                        l10n: l10n,
                      ),
                      _buildLocalizedTableRow(
                        [
                          _buildText(
                            l10n?.dateRange ?? 'Date Range',
                            style: pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                          _buildText(':',
                              style: pw.TextStyle(
                                  fontSize: 10, color: PdfColors.grey700)),
                          _buildText(
                            '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.black,
                            ),
                            align:
                                isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                          ),
                        ],
                        l10n: l10n,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Summary Section
            _buildLocalizedHeader(l10n?.summary ?? 'Summary',
                level: 1, l10n: l10n),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                _buildLocalizedTableRow(
                  [
                    _buildTableCell(
                      l10n?.startingBalance ?? 'Starting Balance',
                      fmt(startingBalance),
                      null,
                      l10n,
                    ),
                    _buildTableCell(
                      l10n?.endingBalance ?? 'Ending Balance',
                      fmt(endingBalance),
                      null,
                      l10n,
                    ),
                  ],
                  l10n: l10n,
                ),
                _buildLocalizedTableRow(
                  [
                    _buildTableCell(
                      l10n?.totalCredits ?? 'Total Credits',
                      fmt(totalCredits),
                      ExportService.getIncomePdfColor(),
                      l10n,
                    ),
                    _buildTableCell(
                      l10n?.totalDebits ?? 'Total Debits',
                      fmt(totalDebits),
                      ExportService.getExpensePdfColor(),
                      l10n,
                    ),
                  ],
                  l10n: l10n,
                ),
              ],
            ),
            pw.SizedBox(height: 30),

            // Entries Section
            _buildLocalizedHeader(l10n?.transactions ?? 'Transactions',
                level: 1, l10n: l10n),
            pw.SizedBox(height: 10),
            if (entries.isEmpty)
              _buildText(
                l10n?.noStatementEntries ??
                    'No statement entries in this date range.',
                style: pw.TextStyle(color: PdfColors.grey700),
                align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
              )
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FixedColumnWidth(80),
                  1: const pw.FlexColumnWidth(3),
                  2: const pw.FixedColumnWidth(80),
                  3: const pw.FixedColumnWidth(80),
                  4: const pw.FixedColumnWidth(100),
                },
                children: [
                  _buildLocalizedTableRow(
                    [
                      _buildTableHeaderCell(l10n?.date ?? 'Date'),
                      _buildTableHeaderCell(l10n?.description ?? 'Description'),
                      _buildTableHeaderCell(l10n?.debit ?? 'Debit'),
                      _buildTableHeaderCell(l10n?.credit ?? 'Credit'),
                      _buildTableHeaderCell(l10n?.runningBalance ?? 'Balance'),
                    ],
                    l10n: l10n,
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                  ),
                  ...entries.reversed.map((entry) {
                    final isDebit = entry.entryType == StatementEntryType.debit;
                    final amountColor = isDebit
                        ? ExportService.getExpensePdfColor()
                        : ExportService.getIncomePdfColor();

                    // Extract clean description if tabular
                    String cleanDescription = entry.description ?? '';
                    if (TabularParser.isTabular(cleanDescription)) {
                      cleanDescription =
                          TabularParser.parse(cleanDescription).$1;
                    }
                    if (cleanDescription.isEmpty) {
                      cleanDescription = entry.title;
                    }

                    return _buildLocalizedTableRow(
                      [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(
                              dateFormat.format(entry.date),
                              style: const pw.TextStyle(fontSize: 9),
                              align: isRtl
                                  ? pw.TextAlign.right
                                  : pw.TextAlign.left,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: isRtl
                                ? pw.Alignment.centerRight
                                : pw.Alignment.centerLeft,
                            child: _buildText(
                              cleanDescription,
                              style: const pw.TextStyle(fontSize: 9),
                              align: isRtl
                                  ? pw.TextAlign.right
                                  : pw.TextAlign.left,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: _buildText(
                              isDebit ? fmt(entry.amount) : '-',
                              style: pw.TextStyle(
                                fontSize: 9,
                                color: isDebit ? amountColor : PdfColors.black,
                              ),
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: _buildText(
                              !isDebit ? fmt(entry.amount) : '-',
                              style: pw.TextStyle(
                                fontSize: 9,
                                color: !isDebit ? amountColor : PdfColors.black,
                              ),
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Container(
                            alignment: pw.Alignment.centerLeft,
                            child: _buildText(
                              fmt(entry.runningBalance),
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                      l10n: l10n,
                    );
                  }),
                ],
              ),
          ];
        },
      ),
    );

    return pdf;
  }

  // Helper method to build category table
  pw.Widget _buildCategoryTable(
      List<dynamic> categories,
      String currency,
      int decimalPlaces,
      PdfColor Function(String) hexToPdfColor,
      pw.Font? materialIconsFont,
      PdfColor defaultColor,
      {ExportService? self,
      AppLocalizations? l10n,
      AppCurrency? currencyObj}) {
    final service = self ?? this;
    double total = 0;
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);
    for (var cat in categories) {
      if (cat is CategoryExpense) {
        total += cat.totalAmount;
      } else if (cat is CategoryIncome) {
        total += cat.totalAmount;
      }
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(3), // Category (with icon)
        1: const pw.FixedColumnWidth(80), // Percentage
        2: const pw.FixedColumnWidth(100), // Amount
      },
      children: [
        service._buildLocalizedTableRow(
          [
            _buildTableHeaderCell(l10n?.category ?? 'Category'),
            _buildTableHeaderCell(l10n?.percentage ?? 'Percentage'),
            _buildTableHeaderCell(l10n?.amount ?? 'Amount'),
          ],
          l10n: l10n,
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        ),
        ...categories.map((cat) {
          final category = cat is CategoryExpense
              ? cat.category
              : (cat as CategoryIncome).category;
          final amount = cat is CategoryExpense
              ? cat.totalAmount
              : (cat as CategoryIncome).totalAmount;
          final percentage = total > 0 ? (amount / total) * 100 : 0.0;
          final categoryColor = category.color != null
              ? hexToPdfColor(category.color!)
              : defaultColor;

          final formattedAmount = currencyObj != null
              ? AmountFormatter.formatWithCurrency(amount, currencyObj)
              : AmountFormatter.formatWithCurrency(
                  amount, currency, decimalPlaces);

          return service._buildLocalizedTableRow(
            [
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Container(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Row(
                    children: [
                      pw.SizedBox(
                        width: 12,
                        height: 12,
                        child: service._buildCategoryIcon(
                            category.icon, categoryColor, materialIconsFont),
                      ),
                      pw.SizedBox(width: 4),
                      pw.Expanded(
                        child: service._buildText(
                          service._getLocalizedCategoryName(
                              category.name, l10n),
                          style: const pw.TextStyle(fontSize: 9),
                          align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Container(
                  alignment: pw.Alignment.centerLeft,
                  child: service._buildText(
                    '${percentage.toStringAsFixed(1)}%',
                    style: pw.TextStyle(fontSize: 9, color: categoryColor),
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Container(
                  alignment: pw.Alignment.centerLeft,
                  child: service._buildText(
                    formattedAmount,
                    style: pw.TextStyle(fontSize: 9, color: categoryColor),
                  ),
                ),
              ),
            ],
            l10n: l10n,
          );
        }),
      ],
    );
  }

  // Helper method to build status row
  pw.TableRow _buildStatusRow(String label, double amount, Color color,
      String currency, int decimalPlaces,
      {AppLocalizations? l10n, AppCurrency? currencyObj}) {
    final pdfColor = PdfColor(color.r, color.g, color.b);
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);
    final formattedAmount = currencyObj != null
        ? AmountFormatter.formatWithCurrency(amount, currencyObj)
        : AmountFormatter.formatWithCurrency(amount, currency, decimalPlaces);
    return _buildLocalizedTableRow(
      [
        pw.Padding(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Container(
            alignment:
                isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
            child: _buildText(_getLocalizedStatus(label, l10n),
                style: const pw.TextStyle(fontSize: 9),
                align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Container(
            alignment:
                isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
            child: _buildText(formattedAmount,
                style: pw.TextStyle(fontSize: 9, color: pdfColor),
                align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
          ),
        ),
      ],
      l10n: l10n,
    );
  }

  // Helper method to build visual category chart (horizontal bars)
  pw.Widget _buildVisualCategoryChart(List<dynamic> categories, String currency,
      PdfColor Function(String) hexToPdfColor, PdfColor defaultColor,
      {ExportService? self, AppLocalizations? l10n}) {
    double total = 0;
    for (var cat in categories) {
      if (cat is CategoryExpense) {
        total += cat.totalAmount;
      } else if (cat is CategoryIncome) {
        total += cat.totalAmount;
      }
    }

    if (total == 0 || categories.isEmpty) {
      return pw.SizedBox(height: 0);
    }

    // Get top 5 categories for visualization
    final topCategories = categories.take(5).toList();
    final maxAmount = topCategories.isNotEmpty
        ? (topCategories.first is CategoryExpense
            ? (topCategories.first as CategoryExpense).totalAmount
            : (topCategories.first as CategoryIncome).totalAmount)
        : 0.0;

    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment:
            isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
        children: [
          _buildText(
              l10n?.incomeVsExpenseTrendVisual ?? 'Top Categories (Visual)',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
          pw.SizedBox(height: 8),
          ...topCategories.map((cat) {
            final category = cat is CategoryExpense
                ? cat.category
                : (cat as CategoryIncome).category;
            final amount = cat is CategoryExpense
                ? cat.totalAmount
                : (cat as CategoryIncome).totalAmount;
            final percentage = total > 0 ? (amount / total) : 0.0;
            final categoryColor = category.color != null
                ? hexToPdfColor(category.color!)
                : defaultColor;
            final barWidth = maxAmount > 0 ? (amount / maxAmount) : 0.0;

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Column(
                crossAxisAlignment: isRtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: isRtl
                        ? [
                            _buildText(
                              '${(percentage * 100).toStringAsFixed(1)}%',
                              style: pw.TextStyle(
                                  fontSize: 8, color: categoryColor),
                            ),
                            pw.Expanded(
                              child: _buildText(
                                _getLocalizedCategoryName(category.name, l10n),
                                style: const pw.TextStyle(fontSize: 8),
                                align: pw.TextAlign.left,
                              ),
                            ),
                          ]
                        : [
                            pw.Expanded(
                              child: _buildText(
                                _getLocalizedCategoryName(category.name, l10n),
                                style: const pw.TextStyle(fontSize: 8),
                                align: pw.TextAlign.left,
                              ),
                            ),
                            _buildText(
                              '${(percentage * 100).toStringAsFixed(1)}%',
                              style: pw.TextStyle(
                                  fontSize: 8, color: categoryColor),
                            ),
                          ],
                  ),
                  pw.SizedBox(height: 2),
                  // Visual progress bar
                  pw.Container(
                    height: 8,
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey200,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Stack(
                      alignment: isRtl
                          ? pw.Alignment.centerRight
                          : pw.Alignment.centerLeft,
                      children: [
                        pw.Container(
                          width: 200.0 * barWidth,
                          height: 8,
                          decoration: pw.BoxDecoration(
                            color: categoryColor,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // Helper method to build visual bar chart for monthly trends
  pw.Widget _buildVisualBarChart(
      List<MonthlyFinancials> trends, String currency, int decimalPlaces,
      {ExportService? self, AppLocalizations? l10n}) {
    if (trends.isEmpty) {
      return pw.SizedBox(height: 0);
    }

    // Calculate max value for scaling
    double maxValue = 0;
    for (var trend in trends) {
      if (trend.income > maxValue) maxValue = trend.income;
      if (trend.expense > maxValue) maxValue = trend.expense;
    }
    maxValue = maxValue * 1.1;
    if (maxValue == 0) maxValue = 100;

    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment:
            isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
        children: [
          _buildText(
              l10n?.incomeVsExpenseTrendVisual ??
                  'Income vs Expense Trend (Visual)',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
          pw.SizedBox(height: 8),
          ...trends.asMap().entries.map((entry) {
            final trend = entry.value;
            final incomeBar = maxValue > 0 ? (trend.income / maxValue) : 0.0;
            final expenseBar = maxValue > 0 ? (trend.expense / maxValue) : 0.0;
            final monthLabel = _getLocalizedMonth(trend.month, l10n);

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Column(
                crossAxisAlignment: isRtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  _buildText(
                    monthLabel,
                    style: pw.TextStyle(
                        fontSize: 8, fontWeight: pw.FontWeight.bold),
                    align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                  ),
                  pw.SizedBox(height: 4),
                  // Income bar
                  pw.Row(
                    mainAxisAlignment: isRtl
                        ? pw.MainAxisAlignment.end
                        : pw.MainAxisAlignment.start,
                    children: isRtl
                        ? [
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.income, currency, decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getIncomePdfColor(),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * incomeBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getIncomePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                                l10n?.incomeShort.replaceAll(':', '').trim() ??
                                    'I',
                                style: const pw.TextStyle(fontSize: 7)),
                          ]
                        : [
                            _buildText(
                                l10n?.incomeShort.replaceAll(':', '').trim() ??
                                    'I',
                                style: const pw.TextStyle(fontSize: 7)),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * incomeBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getIncomePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.income, currency, decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getIncomePdfColor(),
                              ),
                            ),
                          ],
                  ),
                  pw.SizedBox(height: 2),
                  // Expense bar
                  pw.Row(
                    mainAxisAlignment: isRtl
                        ? pw.MainAxisAlignment.end
                        : pw.MainAxisAlignment.start,
                    children: isRtl
                        ? [
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.expense, currency, decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getExpensePdfColor(),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * expenseBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getExpensePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                                l10n?.expenseShort.replaceAll(':', '').trim() ??
                                    'E',
                                style: const pw.TextStyle(fontSize: 7)),
                          ]
                        : [
                            _buildText(
                                l10n?.expenseShort.replaceAll(':', '').trim() ??
                                    'E',
                                style: const pw.TextStyle(fontSize: 7)),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * expenseBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getExpensePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.expense, currency, decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getExpensePdfColor(),
                              ),
                            ),
                          ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // Helper method to build visual bar chart for payable/receivable trends
  pw.Widget _buildVisualPayableReceivableChart(
      List<PayableReceivableTrend> trends, String currency, int decimalPlaces,
      {ExportService? self, AppLocalizations? l10n}) {
    if (trends.isEmpty) {
      return pw.SizedBox(height: 0);
    }

    double maxValue = 0;
    for (var trend in trends) {
      if (trend.totalPayable > maxValue) maxValue = trend.totalPayable;
      if (trend.totalReceivable > maxValue) maxValue = trend.totalReceivable;
    }
    maxValue = maxValue * 1.1;
    if (maxValue == 0) maxValue = 100;

    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment:
            isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
        children: [
          _buildText(
              l10n?.payableVsReceivableTrendVisual ??
                  'Payable vs Receivable Trend (Visual)',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              align: isRtl ? pw.TextAlign.right : pw.TextAlign.left),
          pw.SizedBox(height: 8),
          ...trends.asMap().entries.map((entry) {
            final trend = entry.value;
            final payableBar =
                maxValue > 0 ? (trend.totalPayable / maxValue) : 0.0;
            final receivableBar =
                maxValue > 0 ? (trend.totalReceivable / maxValue) : 0.0;
            final monthLabel = _getLocalizedMonth(trend.month, l10n);

            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Column(
                crossAxisAlignment: isRtl
                    ? pw.CrossAxisAlignment.end
                    : pw.CrossAxisAlignment.start,
                children: [
                  _buildText(
                    monthLabel,
                    style: pw.TextStyle(
                        fontSize: 8, fontWeight: pw.FontWeight.bold),
                    align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                  ),
                  pw.SizedBox(height: 4),
                  // Payable bar
                  pw.Row(
                    mainAxisAlignment: isRtl
                        ? pw.MainAxisAlignment.end
                        : pw.MainAxisAlignment.start,
                    children: isRtl
                        ? [
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.totalPayable, currency, decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getPayablePdfColor(),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * payableBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getPayablePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                                l10n?.payableShort.replaceAll(':', '').trim() ??
                                    'P',
                                style: const pw.TextStyle(fontSize: 7)),
                          ]
                        : [
                            _buildText(
                                l10n?.payableShort.replaceAll(':', '').trim() ??
                                    'P',
                                style: const pw.TextStyle(fontSize: 7)),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * payableBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getPayablePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.totalPayable, currency, decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getPayablePdfColor(),
                              ),
                            ),
                          ],
                  ),
                  pw.SizedBox(height: 2),
                  // Receivable bar
                  pw.Row(
                    mainAxisAlignment: isRtl
                        ? pw.MainAxisAlignment.end
                        : pw.MainAxisAlignment.start,
                    children: isRtl
                        ? [
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.totalReceivable,
                                  currency,
                                  decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getReceivablePdfColor(),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * receivableBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getReceivablePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                                l10n?.receivableShort
                                        .replaceAll(':', '')
                                        .trim() ??
                                    'R',
                                style: const pw.TextStyle(fontSize: 7)),
                          ]
                        : [
                            _buildText(
                                l10n?.receivableShort
                                        .replaceAll(':', '')
                                        .trim() ??
                                    'R',
                                style: const pw.TextStyle(fontSize: 7)),
                            pw.SizedBox(width: 4),
                            pw.Container(
                              width: 150.0 * receivableBar,
                              height: 6,
                              decoration: pw.BoxDecoration(
                                color: ExportService.getReceivablePdfColor(),
                                borderRadius: pw.BorderRadius.circular(2),
                              ),
                            ),
                            pw.SizedBox(width: 4),
                            _buildText(
                              AmountFormatter.formatWithCurrency(
                                  trend.totalReceivable,
                                  currency,
                                  decimalPlaces),
                              style: pw.TextStyle(
                                fontSize: 7,
                                color: ExportService.getReceivablePdfColor(),
                              ),
                            ),
                          ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ExportSummary {
  final DateTime startDate;
  final DateTime endDate;
  final int totalTransactions;
  final double totalIncome;
  final double totalExpense;
  final int incomeCount;
  final int expenseCount;
  final double netBalance;

  ExportSummary({
    required this.startDate,
    required this.endDate,
    required this.totalTransactions,
    required this.totalIncome,
    required this.totalExpense,
    required this.incomeCount,
    required this.expenseCount,
    required this.netBalance,
  });
}

// ==========================================================
// FLOWKAROBAR TAX INVOICE GENERATOR SERVICE (B2B2C PDF)
// ==========================================================

extension InvoicePdfExporter on ExportService {
  Future<Uint8List> generateInvoicePDF({
    required Order order,
    required List<OrderItem> items,
    List<OrderLineGroup> groups = const [],
    required Contact? contact,
    required Map<String, String> businessPrefs,
    String? currencySymbol,
    int decimalPlaces = 2,
    Uint8List? logoBytes,
    AppLocalizations? l10n,
  }) async {
    final pdf = pw.Document();

    // Locale fonts — same pattern as transaction PDF export
    final englishFont = await loadEnglishFont();
    final unicodeFont = await loadUnicodeFont();
    final hindiFont = await loadHindiFont();
    final urduFont = await loadUrduFont();
    final isHindiLocale = l10n?.localeName == 'hi';
    final isUrduLocale = l10n?.localeName == 'ur' || l10n?.localeName == 'ar';
    final isRtl = l10n != null && Bidi.isRtlLanguage(l10n.localeName);

    final baseFont = isHindiLocale
        ? (hindiFont ?? unicodeFont ?? englishFont)
        : isUrduLocale
            ? (urduFont ?? unicodeFont ?? englishFont)
            : (englishFont ?? unicodeFont);
    final boldFont = isHindiLocale
        ? (_instHindiFontBold ?? ExportService._unicodeFontBold ?? baseFont)
        : isUrduLocale
            ? (_loadedBoldFonts['ur'] ?? ExportService._unicodeFontBold ?? baseFont)
            : (_instEnglishFontBold ?? ExportService._unicodeFontBold ?? baseFont);

    final theme = pw.ThemeData.withFont(
      base: baseFont,
      bold: boldFont,
      fontFallback: _getSafeFontFallback(
        baseFont: baseFont,
        unicodeFont: unicodeFont,
        hindiFont: hindiFont,
        englishFont: englishFont,
      ),
    );

    pw.ImageProvider? logoImage;
    if (logoBytes != null && logoBytes.isNotEmpty) {
      try {
        logoImage = pw.MemoryImage(logoBytes);
      } catch (_) {
        logoImage = null;
      }
    }

    final companyName = (businessPrefs['company_name'] ??
            businessPrefs['user_name'] ??
            '')
        .trim();
    final companyAddress = (businessPrefs['user_address'] ?? '').trim();
    final invoiceNotes = (businessPrefs['default_invoice_notes'] ?? '').trim();
    final appLogoSvg = await ExportService.loadAppReportLogoSvg();

    final titleText = order.orderType == 'SALE'
        ? (l10n?.taxInvoice ?? 'Tax Invoice')
        : (l10n?.purchaseReceipt ?? 'Purchase Receipt');
    final phoneLabel = l10n?.phoneNumber ?? 'Phone Number';
    final emailLabel = l10n?.email ?? 'Email';
    final addressLabel = l10n?.address ?? 'Address';
    final taxIdLabel = l10n?.businessTaxId ?? 'Tax ID (GSTIN / VAT)';
    final clientTaxLabel = l10n?.clientTaxId ?? 'Client Tax ID';
    final billToLabel = l10n?.billTo ?? 'Bill To';
    final orderNumberLabel = l10n?.orderNumber ?? 'Order Number';
    final dateLabel = l10n?.date ?? 'Date';
    final packageUnit = l10n?.packageUnitShort ?? 'Pkg';
    final dateStr =
        AppDateFormatter.formatDate(order.orderDate, pattern: _dateFormat);

    final descAlign = isRtl ? pw.TextAlign.right : pw.TextAlign.left;
    const numAlign = pw.TextAlign.right;
    final headerCells = [
      _buildInvoiceHeaderCell(
          l10n?.productDescription ?? 'Product Description',
          font: boldFont),
      _buildInvoiceHeaderCell(l10n?.unit ?? 'Unit', font: boldFont),
      _buildInvoiceHeaderCell(l10n?.qtyShort ?? 'Qty', font: boldFont),
      _buildInvoiceHeaderCell(l10n?.unitPrice ?? 'Unit Price', font: boldFont),
      _buildInvoiceHeaderCell(
          l10n?.lineDiscountDetail ?? 'Line discount', font: boldFont),
      _buildInvoiceHeaderCell(l10n?.lineTotal ?? 'Line total', font: boldFont),
    ];

    final companyBlock = pw.Column(
      crossAxisAlignment:
          isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
      children: [
        if (companyName.isNotEmpty)
          _buildText(
            companyName,
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 15,
              fontWeight: pw.FontWeight.bold,
            ),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
          ),
        if (companyAddress.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          _buildText(
            companyAddress,
            style: pw.TextStyle(font: baseFont, fontSize: 8),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
          ),
        ],
        if (businessPrefs['user_phone'] != null) ...[
          pw.SizedBox(height: 2),
          _buildText(
            '$phoneLabel: ${businessPrefs['user_phone']}',
            style: pw.TextStyle(font: baseFont, fontSize: 8),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
          ),
        ],
        if (businessPrefs['user_email'] != null) ...[
          pw.SizedBox(height: 2),
          _buildText(
            '$emailLabel: ${businessPrefs['user_email']}',
            style: pw.TextStyle(font: baseFont, fontSize: 8),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
          ),
        ],
        if (businessPrefs['business_tax_id'] != null) ...[
          pw.SizedBox(height: 2),
          _buildText(
            '$taxIdLabel: ${businessPrefs['business_tax_id']}',
            style: pw.TextStyle(font: baseFont, fontSize: 8),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
          ),
        ],
      ],
    );

    final metaBlock = pw.Column(
      crossAxisAlignment:
          isRtl ? pw.CrossAxisAlignment.start : pw.CrossAxisAlignment.end,
      children: [
        _buildText(
          titleText,
          style: pw.TextStyle(
            font: boldFont,
            fontSize: 16,
            color: PdfColors.blueGrey800,
          ),
          align: isRtl ? pw.TextAlign.left : pw.TextAlign.right,
        ),
        pw.SizedBox(height: 4),
        _buildText(
          '$orderNumberLabel: ${order.orderNumber}',
          style: pw.TextStyle(font: baseFont, fontSize: 9),
          align: isRtl ? pw.TextAlign.left : pw.TextAlign.right,
        ),
        _buildText(
          '$dateLabel: $dateStr',
          style: pw.TextStyle(font: baseFont, fontSize: 8),
          align: isRtl ? pw.TextAlign.left : pw.TextAlign.right,
        ),
      ],
    );

    final logoWidget = logoImage != null
        ? pw.Container(
            width: 48,
            height: 48,
            decoration: pw.BoxDecoration(
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.ClipRRect(
              horizontalRadius: 6,
              verticalRadius: 6,
              child: pw.Image(logoImage, fit: pw.BoxFit.contain),
            ),
          )
        : null;

    final brandingRowChildren = <pw.Widget>[
      if (logoWidget != null) ...[
        logoWidget,
        pw.SizedBox(width: 10),
      ],
      companyBlock,
    ];

    final headerRowChildren = isRtl
        ? [metaBlock, pw.Row(children: brandingRowChildren.reversed.toList())]
        : [
            pw.Row(children: brandingRowChildren),
            metaBlock,
          ];

    final notesBlock = pw.Column(
      crossAxisAlignment:
          isRtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
      children: [
        _buildText(
          l10n?.termsAndNotes ?? 'Terms & Notes',
          style: pw.TextStyle(
              font: boldFont, fontSize: 7, color: PdfColors.grey700),
          align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
        ),
        pw.SizedBox(height: 4),
        pw.Container(
          constraints: const pw.BoxConstraints(maxWidth: 240),
          child: _buildText(
            invoiceNotes.isNotEmpty
                ? invoiceNotes
                : (l10n?.thankYouForBusiness ??
                    'Thank you for your business!'),
            style: pw.TextStyle(
                font: baseFont, fontSize: 7, color: PdfColors.grey600),
            align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
          ),
        ),
      ],
    );

    final symbol = currencySymbol ?? '\$';
    // Invoice amounts always keep the currency symbol on the left of the number.
    String money(num amount) => AmountFormatter.formatWithCurrency(
          amount.toDouble(),
          symbol,
          decimalPlaces,
          false,
        );

    final taxSummaryValue = () {
      final amountText = money(order.taxAmount);
      if (order.taxRate > 0) {
        return '$amountText (${AmountFormatter.formatQuantity(order.taxRate)}%)';
      }
      return amountText;
    }();

    final totalsBlock = pw.Container(
      width: 200,
      child: pw.Column(
        children: [
          _buildInvoiceSummaryRow(
            l10n?.subtotal ?? 'Subtotal',
            money(order.subtotal),
            font: baseFont,
            isRtl: isRtl,
          ),
          if (order.discountAmount > 0)
            _buildInvoiceSummaryRow(
              l10n?.discount ?? 'Discount',
              '- ${money(order.discountAmount)}',
              font: baseFont,
              isRtl: isRtl,
            ),
          if (order.taxAmount > 0 || order.taxRate > 0)
            _buildInvoiceSummaryRow(
              l10n?.tax ?? 'Tax',
              taxSummaryValue,
              font: baseFont,
              isRtl: isRtl,
            ),
          pw.Divider(height: 12, thickness: 0.5),
          _buildInvoiceSummaryRow(
            l10n?.grandTotal ?? 'Grand Total',
            money(order.totalAmount),
            font: boldFont,
            isBold: true,
            isRtl: isRtl,
          ),
        ],
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageTheme: ExportService.buildAppReportPageTheme(
          theme: theme,
          logoSvg: appLogoSvg,
          margin: const pw.EdgeInsets.all(32),
          textDirection:
              isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        ),
        footer: (context) => ExportService.buildAppReportFooter(
          context,
          l10n: l10n,
          logoSvg: appLogoSvg,
        ),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: headerRowChildren,
          ),
          pw.Divider(height: 20, thickness: 0.5, color: PdfColors.grey400),
          if (contact != null) ...[
            pw.Column(
              crossAxisAlignment: isRtl
                  ? pw.CrossAxisAlignment.end
                  : pw.CrossAxisAlignment.start,
              children: [
                _buildText(
                  '$billToLabel:',
                  style: pw.TextStyle(
                      font: boldFont, fontSize: 8, color: PdfColors.grey700),
                  align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                ),
                pw.SizedBox(height: 4),
                _buildText(
                  contact.name,
                  style: pw.TextStyle(font: boldFont, fontSize: 9),
                  align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                ),
                if (contact.phone != null) ...[
                  pw.SizedBox(height: 2),
                  _buildText(
                    '$phoneLabel: ${contact.phone}',
                    style: pw.TextStyle(font: baseFont, fontSize: 8),
                    align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                  ),
                ],
                if (contact.address != null) ...[
                  pw.SizedBox(height: 2),
                  _buildText(
                    '$addressLabel: ${contact.address}',
                    style: pw.TextStyle(font: baseFont, fontSize: 8),
                    align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                  ),
                ],
                if (contact.taxNumber != null) ...[
                  pw.SizedBox(height: 2),
                  _buildText(
                    '$clientTaxLabel: ${contact.taxNumber}',
                    style: pw.TextStyle(font: baseFont, fontSize: 8),
                    align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
                  ),
                ],
              ],
            ),
            pw.SizedBox(height: 20),
          ],
          pw.Table(
            border: const pw.TableBorder(
              left: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              right: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              horizontalInside:
                  pw.BorderSide(color: PdfColors.grey200, width: 0.5),
              verticalInside:
                  pw.BorderSide(color: PdfColors.grey200, width: 0.5),
            ),
            columnWidths: isRtl
                ? {
                    0: const pw.FlexColumnWidth(1.5),
                    1: const pw.FlexColumnWidth(1.2),
                    2: const pw.FlexColumnWidth(1.2),
                    3: const pw.FlexColumnWidth(1),
                    4: const pw.FlexColumnWidth(1),
                    5: const pw.FlexColumnWidth(3),
                  }
                : {
                    0: const pw.FlexColumnWidth(3),
                    1: const pw.FlexColumnWidth(1),
                    2: const pw.FlexColumnWidth(1),
                    3: const pw.FlexColumnWidth(1.2),
                    4: const pw.FlexColumnWidth(1.2),
                    5: const pw.FlexColumnWidth(1.5),
                  },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                children: isRtl ? headerCells.reversed.toList() : headerCells,
              ),
              ..._buildInvoiceItemRows(
                items: items,
                groups: groups,
                decimalPlaces: decimalPlaces,
                font: baseFont,
                fontBold: boldFont,
                unicodeFont: unicodeFont,
                isRtl: isRtl,
                packageUnitLabel: packageUnit,
                descriptionAlign: descAlign,
                numberAlign: numAlign,
                currencySymbol: symbol,
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: isRtl
                ? [totalsBlock, notesBlock]
                : [notesBlock, totalsBlock],
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Alignment _invoiceCellAlignment(pw.TextAlign align) {
    switch (align) {
      case pw.TextAlign.right:
      case pw.TextAlign.end:
        return pw.Alignment.centerRight;
      case pw.TextAlign.left:
      case pw.TextAlign.start:
        return pw.Alignment.centerLeft;
      case pw.TextAlign.center:
      case pw.TextAlign.justify:
      default:
        return pw.Alignment.center;
    }
  }

  /// Table cell with explicit [Align] so center/right work inside [pw.Table].
  /// [forceLtr] keeps currency/amount glyph order (symbol left of number) under RTL pages.
  pw.Widget _buildInvoiceCell(
    String text, {
    pw.Font? font,
    pw.TextAlign align = pw.TextAlign.center,
    bool bold = false,
    PdfColor? color,
    bool forceLtr = false,
  }) {
    pw.Widget child = _buildText(
      text,
      style: pw.TextStyle(
        font: font,
        fontSize: 7.5,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: color,
      ),
      align: align,
    );
    if (forceLtr) {
      child = pw.Directionality(
        textDirection: pw.TextDirection.ltr,
        child: child,
      );
    }
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      child: pw.Align(
        alignment: _invoiceCellAlignment(align),
        child: child,
      ),
    );
  }

  pw.Widget _buildInvoiceHeaderCell(
    String text, {
    pw.Font? font,
  }) {
    // Headers are always visually centered in the column.
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      child: pw.Center(
        child: _buildText(
          text,
          style: pw.TextStyle(
            font: font,
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blueGrey800,
          ),
          align: pw.TextAlign.center,
        ),
      ),
    );
  }

  pw.Widget _buildInvoiceDataCell(
    String text, {
    pw.Font? font,
    pw.TextAlign align = pw.TextAlign.center,
    bool forceLtr = false,
  }) {
    return _buildInvoiceCell(
      text,
      font: font,
      align: align,
      forceLtr: forceLtr,
    );
  }

  /// Indented package component line: LTR `• name` / RTL `name •` with matching side inset.
  pw.Widget _buildInvoicePackageDetailCell({
    required String name,
    required String meta,
    required pw.Font? font,
    required bool isRtl,
  }) {
    const bullet = '•';
    final nameWidget = _buildText(
      '$name$meta',
      style: pw.TextStyle(font: font, fontSize: 7.5),
      align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
    );
    final bulletWidget = pw.Text(
      bullet,
      style: pw.TextStyle(font: font, fontSize: 7.5),
    );
    // Force LTR row geometry so page RTL cannot swap bullet/text.
    // LTR visual: • name   |   RTL visual: name •
    final row = pw.Directionality(
      textDirection: pw.TextDirection.ltr,
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: isRtl
            ? [nameWidget, pw.SizedBox(width: 4), bulletWidget]
            : [bulletWidget, pw.SizedBox(width: 4), nameWidget],
      ),
    );
    return pw.Padding(
      padding: isRtl
          ? const pw.EdgeInsets.fromLTRB(4, 5, 12, 5)
          : const pw.EdgeInsets.fromLTRB(12, 5, 4, 5),
      child: pw.Align(
        alignment:
            isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: row,
      ),
    );
  }

  /// LTR: label left | amount right. RTL: amount left | label right.
  /// Amount text is always right-aligned (currency symbol stays left of digits).
  pw.Widget _buildInvoiceSummaryRow(
    String label,
    String value, {
    pw.Font? font,
    bool isBold = false,
    bool isRtl = false,
  }) {
    final labelCell = pw.Align(
      alignment: isRtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
      child: _buildText(
        label,
        style: pw.TextStyle(
          font: font,
          fontSize: isBold ? 8.5 : 7.5,
          color: isBold ? PdfColors.black : PdfColors.grey700,
        ),
        align: isRtl ? pw.TextAlign.right : pw.TextAlign.left,
      ),
    );
    final valueCell = pw.Directionality(
      textDirection: pw.TextDirection.ltr,
      child: pw.Align(
        alignment: pw.Alignment.centerRight,
        child: _buildText(
          value,
          style: pw.TextStyle(
            font: font,
            fontSize: isBold ? 8.5 : 7.5,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
          align: pw.TextAlign.right,
        ),
      ),
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Directionality(
        textDirection: pw.TextDirection.ltr,
        child: pw.Table(
          columnWidths: isRtl
              ? const {
                  0: pw.FixedColumnWidth(110),
                  1: pw.FlexColumnWidth(),
                }
              : const {
                  0: pw.FlexColumnWidth(),
                  1: pw.FixedColumnWidth(110),
                },
          children: [
            pw.TableRow(
              children: isRtl
                  ? [valueCell, labelCell]
                  : [labelCell, valueCell],
            ),
          ],
        ),
      ),
    );
  }

  /// Package commercial rows + component details, then standalone product lines.
  List<pw.TableRow> _buildInvoiceItemRows({
    required List<OrderItem> items,
    required List<OrderLineGroup> groups,
    required int decimalPlaces,
    required pw.Font? font,
    required pw.Font? fontBold,
    required pw.Font? unicodeFont,
    required bool isRtl,
    required String packageUnitLabel,
    required pw.TextAlign descriptionAlign,
    required pw.TextAlign numberAlign,
    required String currencySymbol,
  }) {
    final rows = <pw.TableRow>[];
    final groupedIds = <String>{};
    final descFont = font ?? unicodeFont;

    List<pw.Widget> cells(List<pw.Widget> ordered) =>
        isRtl ? ordered.reversed.toList() : ordered;

    // Symbol always on the left of the amount (not flipped for RTL locale).
    String money(num amount) => AmountFormatter.formatWithCurrency(
          amount.toDouble(),
          currencySymbol,
          decimalPlaces,
          false,
        );

    String discountCell({
      required double listUnit,
      required double discUnit,
      required double lineDisc,
    }) {
      final amountText = money(lineDisc);
      final pct = SaleLinePricing.unitDiscountPercent(
        listUnitPrice: listUnit,
        discountedUnitPrice: discUnit,
      );
      if (pct > 1e-9) {
        return '$amountText (${AmountFormatter.formatDiscountPercent(pct)}%)';
      }
      return amountText;
    }

    for (final group in groups) {
      final members =
          items.where((i) => i.groupUuid == group.uuid).toList();
      for (final m in members) {
        groupedIds.add(m.uuid);
      }

      final listUnit = group.unitPrice;
      final discUnit = group.discountedUnitPrice ?? group.unitPrice;
      final pkgQty = group.packageQty;
      final lineDisc = group.discountAmount;
      final lineTotal = (pkgQty * discUnit);
      final unitLabel =
          group.unit.trim().isEmpty ? packageUnitLabel : group.unit.trim();

      rows.add(
        pw.TableRow(
          children: cells([
            _buildInvoiceDataCell(group.nameSnapshot,
                font: fontBold ?? descFont, align: descriptionAlign),
            _buildInvoiceDataCell(unitLabel, font: descFont),
            _buildInvoiceDataCell(
              AmountFormatter.formatQuantity(pkgQty),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
            _buildInvoiceDataCell(
              money(listUnit),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
            _buildInvoiceDataCell(
              discountCell(
                listUnit: listUnit,
                discUnit: discUnit,
                lineDisc: lineDisc,
              ),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
            _buildInvoiceDataCell(
              money(lineTotal),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
          ]),
        ),
      );

      for (final c in members) {
        final perPkg = c.bundleComponentQty;
        final meta = perPkg != null && perPkg > 0
            ? ' (${AmountFormatter.formatQuantity(perPkg)} ${c.unit}/$unitLabel)'
            : '';
        rows.add(
          pw.TableRow(
            children: cells([
              _buildInvoicePackageDetailCell(
                name: c.productNameSnapshot,
                meta: meta,
                font: descFont,
                isRtl: isRtl,
              ),
              _buildInvoiceDataCell('', font: descFont),
              _buildInvoiceDataCell(
                AmountFormatter.formatQuantity(c.quantity),
                font: font,
                align: numberAlign,
                forceLtr: true,
              ),
              _buildInvoiceDataCell('—',
                  font: font, align: numberAlign, forceLtr: true),
              _buildInvoiceDataCell('—',
                  font: font, align: numberAlign, forceLtr: true),
              _buildInvoiceDataCell('—',
                  font: font, align: numberAlign, forceLtr: true),
            ]),
          ),
        );
      }
    }

    for (final item in items) {
      if (groupedIds.contains(item.uuid)) continue;
      final discUnit = item.discountedUnitPrice ??
          (item.quantity > 0
              ? item.unitPrice - (item.discountAmount / item.quantity)
              : item.unitPrice);
      final itemTotal = (item.quantity * discUnit);
      rows.add(
        pw.TableRow(
          children: cells([
            _buildInvoiceDataCell(item.productNameSnapshot,
                font: descFont, align: descriptionAlign),
            _buildInvoiceDataCell(item.unit, font: descFont),
            _buildInvoiceDataCell(
              AmountFormatter.formatQuantity(item.quantity),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
            _buildInvoiceDataCell(
              money(item.unitPrice),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
            _buildInvoiceDataCell(
              discountCell(
                listUnit: item.unitPrice,
                discUnit: discUnit,
                lineDisc: item.discountAmount,
              ),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
            _buildInvoiceDataCell(
              money(itemTotal),
              font: font,
              align: numberAlign,
              forceLtr: true,
            ),
          ]),
        ),
      );
    }

    return rows;
  }
}
