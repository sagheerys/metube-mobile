// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'mt_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class MTLocalizationsAr extends MTLocalizations {
  MTLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get about => 'عن التطبيق';

  @override
  String get aboutApp => 'عن التطبيق';

  @override
  String get aboutDescriptionLite =>
      'تطبيق خفيف وسريع لتحميل الفيديوهات من مختلف المنصات عبر سيرفر MeTube، يسحبها إلى جهازك ثم ينظّف السيرفر، وفيه مشغل مدمج وقوائم تشغيل.';

  @override
  String get aboutDescriptionSuper =>
      'نسخة مالك السيرفر: مكتبة واحدة تجمع ما على السيرفر وما على جهازك، وبثّ من السيرفر، ووسوم، وإتاحة دون اتصال، وتحميل دفعي، وتبديل بين عناوين السيرفر.';

  @override
  String get activeDownloads => 'التحميلات النشطة';

  @override
  String activeDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تحميلاً جارياً',
      few: '$count تحميلات جارية',
      two: 'تحميلان جاريان',
      one: 'تحميل واحد جارٍ',
    );
    return '$_temp0';
  }

  @override
  String get activeDownloadsSheet => 'التحميلات الجارية';

  @override
  String get activeNow => 'نشط الآن';

  @override
  String get addEndpoint => 'أضف عنواناً';

  @override
  String get addLinkFab => 'إضافة رابط';

  @override
  String get addTo => 'أضف إلى…';

  @override
  String get addToFavorites => 'أضف للمفضلة';

  @override
  String get addToPlaylist => 'إضافة إلى قائمة';

  @override
  String get addUrl => 'إضافة رابط';

  @override
  String addedNToServer(int count) {
    return 'أُضيف $count إلى السيرفر';
  }

  @override
  String get addedToFavorites => 'أُضيف إلى المفضلة';

  @override
  String addedToPlaylistCount(int count) {
    return 'أُضيف $count إلى القائمة';
  }

  @override
  String get addingToServer => 'جارٍ الإرسال إلى السيرفر…';

  @override
  String get aiAllStopped => 'متوقف كله';

  @override
  String get aiAllStoppedBody =>
      'الذكاء الاصطناعي متوقف كله: لا يُرسل شيء إلى مزوّد، ولا يقرأ المساعد المربوط شيئاً، وينتظر سائر العمل على هذا الجهاز؛ أما التفريغ الصوتي وقراءة نص الشاشة فيستمران لأنهما لا يرسلان شيئاً. وما أُنتج يبقى.';

  @override
  String get aiAllStoppedBodyPhone =>
      'الذكاء الاصطناعي متوقف كله: لا يُرسل شيء إلى مزوّد؛ أما السماع على الجوال فيستمر لأنه لا يرسل شيئاً. وما أُنتج يبقى.';

  @override
  String get aiAnswerCopied => 'نُسخ رد النموذج';

  @override
  String get aiAutoPerDay => 'العمل التلقائي في اليوم';

  @override
  String get aiAutoPerDayField => 'مقاطع في اليوم';

  @override
  String get aiAutoPerDayHint =>
      'ما زاد ينتظر موافقتك. يحمي من اشتراك ينزّل مئات المقاطع دفعةً واحدة.';

  @override
  String aiAutoPerDayValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حتى $count مقطع',
      many: 'حتى $count مقطعاً',
      few: 'حتى $count مقاطع',
      two: 'حتى مقطعين',
      one: 'حتى مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get aiBackgroundText => 'يُكمل عمل الذكاء الاصطناعي في الخلفية…';

  @override
  String get aiBackgroundTitle => 'قيد المعالجة';

  @override
  String get aiCapField => 'توكن في الشهر';

  @override
  String aiCapNear(int percent) {
    return 'صُرف $percent% من سقف هذا الشهر. وعند السقف يقف عمل الذكاء حتى ترفعه.';
  }

  @override
  String get aiCapRaise => 'ارفع السقف';

  @override
  String aiCapReached(String cap) {
    return 'بلغ هذا الشهر سقفه ($cap توكن)، فلا يُرسل عمل للذكاء حتى ترفعه أو يبدأ شهر جديد.';
  }

  @override
  String get aiCapRemove => 'بلا سقف';

  @override
  String get aiCapTitle => 'السقف الشهري';

  @override
  String get aiChangeProviderBody =>
      'المفتاح مربوط بعنوان مزوّده، فلا يُرسل إلى عنوان آخر. ستلصق مفتاح المزوّد الجديد في المعالج.';

  @override
  String get aiChangeProviderNote => 'ما وُلِّد سابقاً يبقى ولا يُعاد توليده.';

  @override
  String get aiChangeProviderTitle => 'تغيير المزوّد يمسح المفتاح المحفوظ';

  @override
  String get aiCheckKey => 'المفتاح مقبول';

  @override
  String get aiCheckKeyFailed => 'المفتاح لم يُقبل';

  @override
  String get aiCheckKeyLocal => 'لا يلزم مفتاح';

  @override
  String get aiCheckModels => 'قائمة النماذج قُرئت';

  @override
  String get aiCheckModelsFailed => 'لا نماذج في القائمة';

  @override
  String aiCheckReach(String host) {
    return 'وصلنا إلى $host';
  }

  @override
  String aiCheckReachFailed(String host) {
    return 'تعذّر الوصول إلى $host';
  }

  @override
  String get aiCheckStructured => 'المخرج المنظَّم يعمل';

  @override
  String get aiCheckStructuredFailed => 'لم يأتِ جواب بالشكل المطلوب';

  @override
  String get aiChooseOtherModel => 'اختر نموذجاً آخر';

  @override
  String get aiContextField => 'توكن';

  @override
  String get aiContextTitle => 'سياق النموذج';

  @override
  String get aiCopyAnswer => 'انسخ رد النموذج';

  @override
  String get aiCopyErrorDetails => 'انسخ تفاصيل الخطأ';

  @override
  String get aiDeleteKeyBody =>
      'يتوقف التلخيص والوسم والترجمة من أزرار التطبيق، وما وُلِّد يبقى.';

  @override
  String get aiDeleteKeyNote =>
      'حذفه هنا لا يلغيه عند المزوّد. إن شككت في أنه تسرّب فألغِه من صفحة المفاتيح عنده.';

  @override
  String get aiDeleteKeyTitle => 'حذف المفتاح من هذا الجهاز؟';

  @override
  String get aiEraseButton => 'احذف…';

  @override
  String get aiErased => 'حُذف ما أنتجه الذكاء الاصطناعي.';

  @override
  String get aiEraseEverywhere =>
      'يُحذف من هذا الجهاز ومن أجهزتك الأخرى، ولا تعيده المزامنة.';

  @override
  String get aiEraseGo => 'احذف الكل';

  @override
  String get aiEraseHint => 'لا يمسّ نصوص المنصة، ولا الوسوم التي وضعتها بيدك.';

  @override
  String get aiEraseRow => 'احذف كل ما أنتجه';

  @override
  String get aiEraseStays =>
      'يبقى: المقاطع نفسها، ونصوص المنصة، والوسوم التي وضعتها بيدك. وإعادة توليد ما حُذف تُكلِّف من جديد.';

  @override
  String get aiEraseTitle => 'حذف كل ما أنتجه الذكاء الاصطناعي؟';

  @override
  String get aiEraseWhat => 'يُحذف:';

  @override
  String get aiErrorDetailsCopied => 'نُسخت تفاصيل الخطأ';

  @override
  String get aiFailAiOff =>
      'الذكاء الاصطناعي متوقف كله. أعد تشغيله من أعلى إعدادات الذكاء الاصطناعي.';

  @override
  String get aiFailCancelled => 'أُلغي.';

  @override
  String get aiFailCertificate =>
      'تعذّر التحقق من شهادة المزوّد. راجع تاريخ هذا الجهاز ووقته.';

  @override
  String get aiFailCutAfterSend =>
      'انقطع الرد. قد يكون المزوّد احتسب هذا الطلب.';

  @override
  String get aiFailDailyCap =>
      'بلغ العمل التلقائي اليوم سقفه، والباقي ينتظر موافقتك.';

  @override
  String get aiFailDailyQuota =>
      'نفدت الطلبات المجانية لهذا اليوم. يُستأنف العمل غداً.';

  @override
  String get aiFailInputTooLong => 'المقطع أطول مما يتّسع له هذا النموذج.';

  @override
  String get aiFailKeyRejected => 'المزوّد رفض المفتاح. راجعه في صفحة المزوّد.';

  @override
  String get aiFailLocalInputCut =>
      'لم يقرأ النموذج إلا جزءاً من النص. اضبط سياق النموذج على ما يستعمله البرنامج.';

  @override
  String get aiFailLocalModelMissing =>
      'لا نموذج منزَّل في برنامجك المحلي. نزّل نموذجاً منه، ثم أعد الاختبار.';

  @override
  String get aiFailLocalModelTooBig =>
      'النموذج لم يُحمَّل في المهلة. قد لا يتّسع له جهازك، فاختر أصغر.';

  @override
  String get aiFailLocalOnly => '«محلي فقط» مفعّل، وهذا العنوان خارج شبكتك.';

  @override
  String get aiFailMalformed => 'رد النموذج لم يأتِ بالشكل المطلوب.';

  @override
  String aiFailModelUnavailable(String model) {
    return 'النموذج $model غير متاح. اختر غيره.';
  }

  @override
  String get aiFailMonthlyCap =>
      'بلغ هذا الشهر السقف الذي وضعته، فلم يُرسل شيء. ارفعه من صفحة المزوّد.';

  @override
  String get aiFailNotAProvider =>
      'هذا العنوان لا يردّ كما يردّ مزوّد ذكاء اصطناعي. راجعه.';

  @override
  String get aiFailOtherHost =>
      'لم يُرسل الطلب: كان يشير إلى عنوان غير عنوان المزوّد.';

  @override
  String get aiFailOutOfCredit => 'نفد رصيدك عند المزوّد أو بلغ حدّه.';

  @override
  String get aiFailPlainHttp =>
      'عنوان http خارج شبكتك يرسل النص بلا تشفير. استعمل https.';

  @override
  String get aiFailPrivateClip =>
      'هذا المقطع في مجلد خاص أو عليه وسم خاص، فلا يُرسل إلى مزوّد على الإنترنت.';

  @override
  String get aiFailProviderDown => 'المزوّد لا يستجيب الآن.';

  @override
  String aiFailRateLimited(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds ثانية',
      many: '$seconds ثانية',
      few: '$seconds ثوانٍ',
      two: 'ثانيتين',
      one: 'ثانية واحدة',
    );
    return 'المزوّد يطلب التمهّل. يُستأنف بعد $_temp0.';
  }

  @override
  String get aiFailRateLimitedSoon => 'المزوّد يطلب التمهّل. يُستأنف بعد قليل.';

  @override
  String get aiFailRefused => 'رفض النموذج معالجة هذا المقطع.';

  @override
  String get aiFailServer => 'تعذّر الوصول إلى السيرفر لجلب المقطع.';

  @override
  String get aiFailThinkingSpent =>
      'النموذج صرف حدّه كله في التفكير ولم يكتب جواباً. اختر نموذجاً لا يفكّر قبل الجواب.';

  @override
  String get aiFailTruncated => 'الرد انقطع قبل تمامه.';

  @override
  String aiFailUnknown(String code) {
    return 'خطأ من المزوّد ($code).';
  }

  @override
  String get aiFailUnreachable => 'تعذّر الوصول إلى المزوّد.';

  @override
  String get aiFailUnreachableLocal =>
      'الجهاز الذي يشغّل النموذج مطفأ أو خارج شبكتك.';

  @override
  String get aiHeldRun => 'نفّذها الآن';

  @override
  String get aiHeldSkip => 'تخطّها';

  @override
  String get aiHeldTitle => 'ينتظر موافقتك';

  @override
  String aiHeldValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عمل تلقائي فوق حدّ اليوم.',
      many: '$count عملاً تلقائياً فوق حدّ اليوم.',
      few: '$count أعمال تلقائية فوق حدّ اليوم.',
      two: 'عملان تلقائيان فوق حدّ اليوم.',
      one: 'عمل تلقائي واحد فوق حدّ اليوم.',
    );
    return '$_temp0';
  }

  @override
  String get aiKeyClipboardNote =>
      'بعد الحفظ يُمسح المفتاح من الحافظة إن كان ما زال فيها.';

  @override
  String get aiKeyPaste => 'الصق';

  @override
  String get aiKeyPasteNothing => 'لا مفتاح في الحافظة.';

  @override
  String aiMadeAutoTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'وسوم تلقائية على $count مقطع',
      many: 'وسوم تلقائية على $count مقطعاً',
      few: 'وسوم تلقائية على $count مقاطع',
      two: 'وسوم تلقائية على مقطعين',
      one: 'وسوم تلقائية على مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get aiMadeNothing => 'لم يُنتج شيء بعد.';

  @override
  String aiMadeScreenTexts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نص شاشة',
      many: '$count نصَّ شاشة',
      few: '$count نصوص شاشة',
      two: 'نصّا شاشة',
      one: 'نص شاشة واحد',
    );
    return '$_temp0';
  }

  @override
  String aiMadeSummaries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملخص',
      many: '$count ملخصاً',
      few: '$count ملخصات',
      two: 'ملخصان',
      one: 'ملخص واحد',
    );
    return '$_temp0';
  }

  @override
  String get aiMadeTitle => 'ما أنتجه الذكاء الاصطناعي';

  @override
  String aiMadeTranscriptions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تفريغ آلي',
      many: '$count تفريغاً آلياً',
      few: '$count تفريغات آلية',
      two: 'تفريغان آليان',
      one: 'تفريغ آلي واحد',
    );
    return '$_temp0';
  }

  @override
  String aiMadeTranslations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ترجمة آلية',
      many: '$count ترجمةً آلية',
      few: '$count ترجمات آلية',
      two: 'ترجمتان آليتان',
      one: 'ترجمة آلية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get aiMentionBook => 'كتاب';

  @override
  String get aiMentionOnScreen => 'على الشاشة';

  @override
  String get aiMentionOther => 'أخرى';

  @override
  String get aiMentionPerson => 'شخص';

  @override
  String get aiMentionProgram => 'برنامج';

  @override
  String get aiMentionRepository => 'مستودع';

  @override
  String get aiMentionService => 'خدمة';

  @override
  String get aiMentionSystem => 'نظام';

  @override
  String get aiMentionTool => 'أداة';

  @override
  String get aiMentionWebsite => 'موقع';

  @override
  String get aiModelNone => 'لم يُختر بعد';

  @override
  String get aiModelPickerEmpty => 'المزوّد لم يسرد نماذج، فاكتب الاسم.';

  @override
  String get aiModelPickerTitle => 'اختر نموذجاً';

  @override
  String get aiModelTypeOwn => 'اكتب اسم نموذج';

  @override
  String get aiModelsReading => 'تُقرأ النماذج من المزوّد…';

  @override
  String aiNoticeBatchDone(String where) {
    return 'انتهت الدفعة: $where';
  }

  @override
  String aiNoticeBatchStopped(String where) {
    return 'توقّفت الدفعة: $where';
  }

  @override
  String aiNoticeHearFailed(String title) {
    return 'لم يتمّ سماع «$title»';
  }

  @override
  String aiNoticeHeard(String title) {
    return 'النص جاهز: «$title»';
  }

  @override
  String get aiNoticeHeardBody => 'افتحه لتقرأه.';

  @override
  String aiNoticeSummarised(String title) {
    return 'لُخّص «$title»';
  }

  @override
  String get aiNoticeSummarisedBody => 'افتحه لتقرأ الملخص.';

  @override
  String aiNoticeSummaryFailed(String title) {
    return 'لم يتمّ تلخيص «$title»';
  }

  @override
  String aiNoticeTagged(String title) {
    return 'وُسم «$title»';
  }

  @override
  String get aiNoticeTaggedBody => 'افتحه في المكتبة.';

  @override
  String aiNoticeTagsFailed(String title) {
    return 'لم يتمّ وسم «$title»';
  }

  @override
  String aiNoticeTranslateFailed(String title) {
    return 'لم تتمّ ترجمة «$title»';
  }

  @override
  String aiNoticeTranslated(String title) {
    return 'تُرجم «$title»';
  }

  @override
  String aiNoticeTranslatedBody(String language) {
    return 'افتحه لتشاهده مترجماً إلى $language.';
  }

  @override
  String get aiNoticesChannel => 'عمل الذكاء';

  @override
  String get aiNoticesHint =>
      'حين يطول عمل الذكاء وأنت خارج التطبيق. والعمل التلقائي لا يُشعرك إلا إن تعثّر.';

  @override
  String get aiNoticesTitle => 'إشعارات المعالجة';

  @override
  String get aiPolicyDependsOnRoute =>
      'ما يحدث له يتوقف على المزوّد الذي يُوجَّه إليه الطلب، ولا يُختار منهم من يحتفظ به.';

  @override
  String get aiPolicyFreeKeyTrains =>
      'بالمفتاح المجاني تصير نصوصك مادة تدريب لنماذجه وقد يقرؤها بشر. أما المفتاح المدفوع فلا.';

  @override
  String get aiPolicyNoTraining30Days =>
      'سياسة هذا المزوّد: لا يدرّب على ما يُرسل، ويحفظه 30 يوماً.';

  @override
  String get aiPolicyNoTrainingAbuse =>
      'سياسة هذا المزوّد: لا يدرّب على ما يُرسل، ويحفظه حتى 30 يوماً لكشف الإساءة.';

  @override
  String get aiPolicyUnchecked =>
      'لم نتحقق من سياسة هذا المزوّد. اقرأها في موقعه قبل أن ترسل شيئاً خاصاً.';

  @override
  String get aiPricesHint =>
      'لكل مليون توكن، كما يكتبها المزوّد. الأسعار تتغيّر، فلا يحفظ التطبيق أسعاراً من عنده.';

  @override
  String get aiPricesInput => 'المدخل';

  @override
  String get aiPricesNone => 'اختر أولاً نموذجاً لأحد الأعمال.';

  @override
  String get aiPricesOutput => 'المخرج';

  @override
  String get aiPricesTitle => 'جدول الأسعار';

  @override
  String aiPrivacyBoth(String folders, String tags) {
    return '$folders و$tags';
  }

  @override
  String aiPrivacyFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مجلد',
      many: '$count مجلداً',
      few: '$count مجلدات',
      two: 'مجلدان',
      one: 'مجلد',
    );
    return '$_temp0';
  }

  @override
  String get aiPrivacyHint =>
      'بيدك أنت ما يُرسل إلى مزوّد وما يراه المساعد المربوط. هنا تستثني ما لا تريد أن يغادر، وترى ما غادر، وتمحو ما أُنتج.';

  @override
  String get aiPrivacyHintPhone =>
      'هنا تستثني ما لا تريد أن يغادر، وترى ما غادر جوالك، وتمحو ما أُنتج.';

  @override
  String get aiPrivacyLinkLine =>
      'ما يراه المساعد المربوط يُضبط من صفحة «ربط مساعد (MCP)».';

  @override
  String aiPrivacyTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وسم',
      many: '$count وسماً',
      few: '$count وسوم',
      two: 'وسمان',
      one: 'وسم',
    );
    return '$_temp0';
  }

  @override
  String get aiPrivacyTitle => 'الخصوصية';

  @override
  String get aiPrivateAdd => 'أضف';

  @override
  String aiPrivateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع مستثنى.',
      many: '$count مقطعاً مستثنى.',
      few: '$count مقاطع مستثناة.',
      two: 'مقطعان مستثنيان.',
      one: 'مقطع واحد مستثنى.',
      zero: 'لا مقطع مستثنى بعد.',
    );
    return '$_temp0';
  }

  @override
  String get aiPrivateEmptyLibrary => 'لا مجلدات ولا وسوم في المكتبة بعد.';

  @override
  String get aiPrivateFolders => 'المجلدات';

  @override
  String get aiPrivateHint =>
      'لا يُرسل منها شيء إلى مزوّد على الإنترنت، ولا يراها المساعد المربوط، ولو طلبت «الكل». والمزوّد الذي في شبكتك يعمل عليها.';

  @override
  String get aiPrivateHintPhone =>
      'لا يُرسل منها شيء إلى مزوّد على الإنترنت. والمزوّد الذي في شبكتك يعمل عليها.';

  @override
  String get aiPrivateNone =>
      'لا شيء مستثنى: كل مقطع يُرسل نصه حين تطلب معالجته.';

  @override
  String get aiPrivateNoneShort => 'لا شيء مستثنى';

  @override
  String aiPrivatePickSum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سيُستثنى $count مقطع',
      many: 'سيُستثنى $count مقطعاً',
      few: 'سيُستثنى $count مقاطع',
      two: 'سيُستثنى مقطعان',
      one: 'سيُستثنى مقطع واحد',
      zero: 'لن يُستثنى أي مقطع',
    );
    return '$_temp0';
  }

  @override
  String aiPrivateRemove(String name) {
    return 'أخرج $name من القائمة الخاصة';
  }

  @override
  String get aiPrivateSyncs =>
      'القائمة تنتقل مع المزامنة، فما استثنيته هنا مستثنى على أجهزتك الأخرى.';

  @override
  String get aiPrivateTags => 'الوسوم';

  @override
  String get aiPrivateTitle => 'مجلدات ووسوم خاصة';

  @override
  String get aiProviderAdd => 'أضف مزوّداً';

  @override
  String get aiProviderAddKey => 'أضف مفتاحاً';

  @override
  String get aiProviderCap => 'سقف شهري';

  @override
  String get aiProviderCapHint =>
      'عند 80% تنبيه، وعند السقف يقف الطابور حتى ترفعه.';

  @override
  String get aiProviderCapNone => 'بلا سقف';

  @override
  String get aiProviderChange => 'غيّر المزوّد';

  @override
  String aiProviderCheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نموذج',
      many: '$count نموذجاً',
      few: '$count نماذج',
      two: 'نموذجان',
      one: 'نموذج واحد',
      zero: 'لا نماذج',
    );
    return 'المفتاح مقبول · المخرج المنظَّم يعمل · $_temp0';
  }

  @override
  String aiProviderCheckSummaryLocal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نموذج',
      many: '$count نموذجاً',
      few: '$count نماذج',
      two: 'نموذجان',
      one: 'نموذج واحد',
      zero: 'لا نماذج',
    );
    return 'المخرج المنظَّم يعمل · $_temp0 في البرنامج';
  }

  @override
  String get aiProviderContext => 'سياق النموذج';

  @override
  String get aiProviderContextHint =>
      'النص الأطول منه يُقسَّم عند فصوله ثم يُجمع. إن رفعت السياق في البرنامج فارفعه هنا أيضاً.';

  @override
  String aiProviderContextValue(int count) {
    return '$count توكن';
  }

  @override
  String get aiProviderDeleteKey => 'احذف';

  @override
  String get aiProviderDeleteKeyLong => 'احذف المفتاح';

  @override
  String get aiProviderDisclosure =>
      'يُرسل إلى المزوّد نص المقطع الذي تطلبه وعنوانه واسم قناته. لا يُرسل الفيديو ولا الصوت.';

  @override
  String get aiProviderDisclosureLocal =>
      'النص لا يغادر شبكتك. والطلبات تمرّ داخلها بلا تشفير، فيراها من يراقب الشبكة.';

  @override
  String get aiProviderEdit => 'غيّر';

  @override
  String get aiProviderHint =>
      'الخدمة التي تولّد الملخص والوسوم والترجمة حين تطلبها من أزرار التطبيق. تدفع لها حسب الاستهلاك بمفتاح API، أو تشغّل نموذجاً في شبكتك بلا كلفة. وربط المساعد (MCP) طريق آخر لا يحتاج مزوّداً.';

  @override
  String get aiProviderHintPhone =>
      'الخدمة التي تولّد الملخص والوسوم والترجمة حين تطلبها من أزرار التطبيق. تدفع لها حسب الاستهلاك بمفتاح API، أو تتصل بنموذج يعمل في شبكتك بلا كلفة.';

  @override
  String get aiProviderKeyHint =>
      'لا يُعرض بعد حفظه، ولا يدخل النسخة الاحتياطية ولا المزامنة.';

  @override
  String get aiProviderKeyMissing => 'لا مفتاح هنا: الصقه من جديد';

  @override
  String get aiProviderKeyMissingHint =>
      'المفتاح لا يُستعاد من نسخة احتياطية ولا تنقله المزامنة.';

  @override
  String get aiProviderKeyNone => 'بلا مفتاح';

  @override
  String get aiProviderKeyNoneHint =>
      'هذا البرنامج لا يطلب مفتاحاً. إن وضعت أمامه وكيلاً بمفتاح فأضفه هنا.';

  @override
  String aiProviderKeySavedComputer(String date) {
    return 'محفوظ على هذا الكمبيوتر · أُضيف $date';
  }

  @override
  String aiProviderKeySavedPhone(String date) {
    return 'محفوظ على هذا الجوال · أُضيف $date';
  }

  @override
  String get aiProviderLocalOnly => 'محلي فقط';

  @override
  String get aiProviderLocalOnlyHint =>
      'لا يُرسل شيء إلا إلى عنوان في شبكتك، والعبرة بالعنوان الذي يُتصل به فعلاً. تفعيله يوقف هذا المزوّد لأنه على الإنترنت.';

  @override
  String get aiProviderLocalOnlyOn => 'مفعّل: لا يُرسل شيء خارج شبكتك.';

  @override
  String get aiProviderNoModel => 'اختر نموذجاً';

  @override
  String get aiProviderNoneBody =>
      'أضف مزوّداً لتعمل أزرار «لخّص» و«ترجم» والوسوم التلقائية. المعالج يأخذك خطوة خطوة، ومنها إنشاء المفتاح.';

  @override
  String get aiProviderNoneBodyPhone =>
      'أضف مزوّداً لتعمل أزرار «لخّص» و«ترجم» هنا. المعالج يأخذك خطوة خطوة.';

  @override
  String get aiProviderNoneKey =>
      'المفتاح لا ينتقل من الكمبيوتر، فالصقه هنا أيضاً إن أردت أن يولّد الجوال بنفسه.';

  @override
  String get aiProviderNoneSync =>
      'ما يولّده الكمبيوتر يصل هنا بالمزامنة، ويُقرأ بلا مزوّد على الجوال.';

  @override
  String get aiProviderNoneTitle => 'لا مزوّد بعد';

  @override
  String get aiProviderNoneTitlePhone => 'لا مزوّد على هذا الجوال';

  @override
  String get aiProviderPrices => 'جدول الأسعار';

  @override
  String get aiProviderReplaceKey => 'استبدل';

  @override
  String get aiProviderReplaceKeyLong => 'استبدل المفتاح';

  @override
  String get aiProviderRowKey => 'المفتاح';

  @override
  String get aiProviderRowProvider => 'المزوّد';

  @override
  String get aiProviderRowTest => 'اختبار الاتصال';

  @override
  String get aiProviderSectionTasks => 'ما يولّده';

  @override
  String get aiProviderSectionUsage => 'الاستهلاك والحدود';

  @override
  String get aiProviderSentEmpty => 'لم يُرسل شيء بعد.';

  @override
  String aiProviderSentLine(String task, int count) {
    return '$task · $count توكن';
  }

  @override
  String get aiProviderSentLog => 'سجل ما أُرسل';

  @override
  String get aiProviderSubscriptionNote =>
      'عندك اشتراك Claude أو ChatGPT فقط؟ الاشتراك لا يشمل مفتاح API. استعمله من «ربط مساعد (MCP)» بلا مفتاح ولا كلفة إضافية.';

  @override
  String get aiProviderTasksNote =>
      'نموذج لكل عمل. وكل ميزة تُفعَّل من إعداداتها حين تصل.';

  @override
  String aiProviderTestFailed(String when) {
    return 'لم ينجح $when';
  }

  @override
  String get aiProviderTesting => 'يُختبر…';

  @override
  String get aiProviderTestLoading =>
      'قد يستغرق تحميل النموذج المحلي دقيقة في المرة الأولى.';

  @override
  String get aiProviderTestNever => 'لم يُختبر بعد';

  @override
  String get aiProviderTestNow => 'اختبر الآن';

  @override
  String aiProviderTestPassed(String when) {
    return 'نجح $when';
  }

  @override
  String get aiProviderThisMonth => 'هذا الشهر';

  @override
  String get aiProviderThisMonthPhone => 'هذا الشهر على هذا الجوال';

  @override
  String get aiProviderTitle => 'المزوّد';

  @override
  String aiProviderUsageAmount(String amount) {
    return 'نحو $amount بحسب جدول أسعارك.';
  }

  @override
  String get aiProviderUsageLocal => 'بلا كلفة، فلا سقف له.';

  @override
  String get aiProviderUsageNoPrice => 'أضف الأسعار لترى مبلغاً.';

  @override
  String aiProviderUsedOfCap(String used, String cap) {
    return '$used من $cap توكن';
  }

  @override
  String aiProviderUsedTokens(String used) {
    return '$used توكن';
  }

  @override
  String get aiQueueResume => 'استأنف الطابور';

  @override
  String aiQueueStopped(String why) {
    return 'وقف الطابور: $why';
  }

  @override
  String get aiSave => 'احفظ';

  @override
  String aiSearchMentionClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في $count مقطع',
      many: 'في $count مقطعاً',
      few: 'في $count مقاطع',
      two: 'في مقطعين',
      one: 'في مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get aiSearchMentions => 'ذُكر في المقاطع';

  @override
  String get aiSearchSummaries => 'في الملخصات';

  @override
  String get aiSentAll => 'السجل كله';

  @override
  String get aiSentCancelled => 'أُلغي';

  @override
  String get aiSentClip => 'المقطع';

  @override
  String get aiSentConnectionTest => 'اختبار الاتصال';

  @override
  String get aiSentDone => 'تمّ';

  @override
  String get aiSentFailed => 'أُرسل ثم فشل';

  @override
  String get aiSentFoot =>
      'ما عليه «أُرسل ثم فشل» غادر هذا الجهاز فعلاً، وقد يكون احتُسب عند المزوّد.';

  @override
  String get aiSentHint => 'كل إرسال إلى مزوّد ونتيجته. بلا محتوى.';

  @override
  String get aiSentHintPhone => 'من هذا الجوال · بلا محتوى';

  @override
  String get aiSentHost => 'إلى';

  @override
  String get aiSentJob => 'العمل';

  @override
  String get aiSentLead =>
      'كل ما غادر هذا الجهاز إلى مزوّد: الوقت والعمل والمقطع والمضيف وعدد التوكن والنتيجة. لا نص مقطع فيه ولا نص رد.';

  @override
  String get aiSentOutcome => 'النتيجة';

  @override
  String get aiSentTime => 'الوقت';

  @override
  String get aiSentTokens => 'التوكن';

  @override
  String get aiStarterAi => 'ذكاء اصطناعي';

  @override
  String get aiStarterBusiness => 'مال وأعمال';

  @override
  String get aiStarterCars => 'سيارات';

  @override
  String get aiStarterCooking => 'طبخ';

  @override
  String get aiStarterDocumentary => 'وثائقي';

  @override
  String get aiStarterEducation => 'تعليم';

  @override
  String get aiStarterEntertainment => 'ترفيه';

  @override
  String get aiStarterGaming => 'ألعاب';

  @override
  String get aiStarterHealth => 'صحة';

  @override
  String get aiStarterHistory => 'تاريخ';

  @override
  String get aiStarterKids => 'أطفال';

  @override
  String get aiStarterLanguages => 'لغات';

  @override
  String get aiStarterMusic => 'موسيقى';

  @override
  String get aiStarterNews => 'أخبار';

  @override
  String get aiStarterProgramming => 'برمجة';

  @override
  String get aiStarterReligion => 'قرآن ودين';

  @override
  String get aiStarterScience => 'علوم';

  @override
  String get aiStarterSports => 'رياضة';

  @override
  String get aiStarterTech => 'تقنية';

  @override
  String get aiStarterTravel => 'سفر';

  @override
  String get aiSummarize => 'لخّص';

  @override
  String get aiSummary => 'الملخص';

  @override
  String get aiSummaryAddressCopied => 'نُسخ العنوان';

  @override
  String get aiSummaryAiOff =>
      'الذكاء الاصطناعي متوقف كله. أعد تشغيله من الإعدادات لتلخيص المقاطع.';

  @override
  String get aiSummaryAssistantMark => 'من المساعد';

  @override
  String get aiSummaryBusy => 'يُلخَّص المقطع';

  @override
  String aiSummaryByAssistant(String name, String date) {
    return 'حفظه مساعدك · $name · $date';
  }

  @override
  String get aiSummaryCopied => 'نُسخ الملخص';

  @override
  String get aiSummaryCopy => 'انسخ';

  @override
  String get aiSummaryCopyAddress => 'انسخ العنوان';

  @override
  String get aiSummaryCopyInstructions => 'انسخ التعليمات';

  @override
  String aiSummaryCost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تلخيصه: نحو $count ألف توكن',
      many: 'تلخيصه: نحو $count ألف توكن',
      few: 'تلخيصه: نحو $count آلاف توكن',
      two: 'تلخيصه: نحو ألفَي توكن',
      one: 'تلخيصه: نحو ألف توكن',
    );
    return '$_temp0';
  }

  @override
  String get aiSummaryCostUnder => 'تلخيصه: أقل من ألف توكن';

  @override
  String get aiSummaryDeleteMessage =>
      'يُحذف هنا ومن أجهزتك المتزامنة، ويبقى المقطع ونصه.';

  @override
  String get aiSummaryDeleteTitle => 'أتحذف هذا الملخص؟';

  @override
  String get aiSummaryEdit => 'عدّل';

  @override
  String get aiSummaryEditTitle => 'عدّل الملخص';

  @override
  String get aiSummaryEditedKeep => 'لا يُكتب فوقه إلا بإذنك';

  @override
  String aiSummaryEditedLine(String date) {
    return 'عدّلته بيدك · $date';
  }

  @override
  String get aiSummaryEditedMark => 'معدَّل باليد';

  @override
  String get aiSummaryExtra => 'تعليماتك';

  @override
  String get aiSummaryExtraExample => 'ركّز على الأوامر والأدوات';

  @override
  String get aiSummaryExtraHint =>
      'تُرسل مع كل ملخص على أنها منك. حتى 400 حرف.';

  @override
  String get aiSummaryFailed => 'لم يتمّ التلخيص';

  @override
  String get aiSummaryFromBoth => 'من الكلام ونص الشاشة';

  @override
  String aiSummaryFromCaptions(String language) {
    return 'من نص المنصة ($language)';
  }

  @override
  String get aiSummaryFromScreen => 'من نص الشاشة';

  @override
  String aiSummaryFromSpeech(String language) {
    return 'من تفريغ آلي ($language)';
  }

  @override
  String aiSummaryFromTranslation(String language) {
    return 'من ترجمة آلية ($language)';
  }

  @override
  String get aiSummaryHas => 'له ملخص';

  @override
  String get aiSummaryInstructionsCopied => 'نُسخت التعليمات';

  @override
  String get aiSummaryInstructionsNote =>
      'أُرسلت حرفياً مع نص المقطع. قواعد النموذج مكتوبة بالإنجليزية أياً كانت لغة الملخص.';

  @override
  String get aiSummaryInstructionsTitle => 'التعليمات المرسلة';

  @override
  String aiSummaryJump(String time) {
    return 'شغّل من $time';
  }

  @override
  String get aiSummaryLength => 'الطول';

  @override
  String aiSummaryLengthAt(String length) {
    return 'الطول: $length';
  }

  @override
  String get aiSummaryLengthLong => 'مفصّل';

  @override
  String get aiSummaryLengthLongHint => 'سبع جمل وثماني نقاط';

  @override
  String get aiSummaryLengthMedium => 'متوسط';

  @override
  String get aiSummaryLengthMediumHint => 'أربع جمل وخمس نقاط';

  @override
  String get aiSummaryLengthNote =>
      'يُعاد هذا الملخص بالطول الذي تختاره، وتُكتب به الملخصات التالية أيضاً.';

  @override
  String get aiSummaryLengthShort => 'قصير';

  @override
  String get aiSummaryLengthShortHint => 'جملتان وثلاث نقاط';

  @override
  String get aiSummaryLengthTitle => 'طول الملخص';

  @override
  String aiSummaryMade(String model, String date) {
    return 'مولَّد بالذكاء الاصطناعي · $model · $date';
  }

  @override
  String get aiSummaryMentions => 'ما ذُكر في المقطع';

  @override
  String get aiSummaryNoModel => 'اختر نموذجاً للملخص في صفحة المزوّد أولاً.';

  @override
  String get aiSummaryNoProvider =>
      'أضف مزوّداً في الإعدادات لتلخيص المقاطع هنا.';

  @override
  String get aiSummaryNoText => 'الملخص يُبنى من نص المقطع. فرّغه أولاً.';

  @override
  String get aiSummaryNoTextAction => 'فرّغه';

  @override
  String get aiSummaryNoTextHere =>
      'الملخص يُبنى من نص المقطع، ولا نص له على هذا الجوال.';

  @override
  String get aiSummaryNone => 'لا ملخص لهذا المقطع';

  @override
  String get aiSummaryNoneYet => 'لا ملخص لهذا المقطع بعد';

  @override
  String get aiSummaryNoteEach =>
      'لا يُلخَّص شيء من هنا: الملخص بطلبك لكل مقطع، حيث تظهر كلفته.';

  @override
  String get aiSummaryNoteKept => 'الملخص الموجود يبقى كما هو حتى تعيد توليده.';

  @override
  String aiSummaryPart(int step, int steps) {
    return 'الجزء $step من $steps';
  }

  @override
  String get aiSummaryPoints => 'أهم ما فيه';

  @override
  String get aiSummaryProviderPage => 'صفحة المزوّد';

  @override
  String get aiSummaryRegenerate => 'أعد التوليد';

  @override
  String get aiSummaryReplace => 'استبدل';

  @override
  String get aiSummaryReplaceMessage => 'يُكتب ملخص جديد فوق الذي عدّلته.';

  @override
  String get aiSummaryReplaceTitle => 'أتستبدل تعديلك؟';

  @override
  String get aiSummaryScreenAfter =>
      'قُرئت الشاشة بعد هذا الملخص، وفيها ما لم يُقل.';

  @override
  String get aiSummaryScreenAfterAction => 'لخّصه مع نص الشاشة';

  @override
  String get aiSummaryScreenNote =>
      'نص الشاشة قُرئ آلياً، وقد تأتي فيه الأسماء بإملاء خاطئ.';

  @override
  String get aiSummaryScreenSetting => 'ما كُتب على الشاشة';

  @override
  String get aiSummaryScreenSettingHint =>
      'حين تكون شاشة المقطع مقروءة، يُلخَّص منها ومن الكلام معاً. يُرسل نصاً لا صورة.';

  @override
  String get aiSummaryShowInstructions => 'اعرض التعليمات';

  @override
  String get aiSummaryStale => 'تغيّر نص المقطع بعد هذا الملخص.';

  @override
  String get aiSummaryStaleAction => 'أعد التلخيص من النص الحالي';

  @override
  String get aiSummaryTerms => 'أسماء تبقى كما هي';

  @override
  String get aiSummaryTermsExample => 'مثلاً: RAG، Transformer، Claude Code';

  @override
  String get aiSummaryTermsHint =>
      'أدوات وأشخاص ومصطلحات يكتبها الملخص كما تكتبها أنت بالضبط، حتى حيث أخطأ فيها التفريغ الآلي.';

  @override
  String get aiSummaryTranscribeFirst =>
      'فرّغ الكلام أولاً، ليُلخَّص من الاثنين';

  @override
  String aiSummaryWithScreen(String source) {
    return '$source ونص الشاشة';
  }

  @override
  String get aiTaskQuestions => 'الأسئلة';

  @override
  String get aiTaskQuestionsCost =>
      'السؤال الواحد: حتى 20 ألف توكن، وأغلبها أقل بكثير';

  @override
  String get aiTaskSummary => 'الملخص';

  @override
  String get aiTaskSummaryCost => 'مقطع مدته ساعة: نحو 9 آلاف توكن';

  @override
  String get aiTaskTags => 'الوسوم التلقائية';

  @override
  String get aiTaskTagsCost => 'أعمال كثيرة خفيفة يكفيها النموذج الأصغر';

  @override
  String get aiTaskTranslation => 'الترجمة';

  @override
  String get aiTaskTranslationCost => 'أغلى الأعمال: مخرجها بحجم مدخلها';

  @override
  String get aiTemplateAnthropic => 'نماذج Claude';

  @override
  String get aiTemplateDeepSeek => 'كلفة منخفضة، وهو الأثبت في تجربتنا';

  @override
  String get aiTemplateGemini =>
      'مجاني لكنه يزدحم كثيراً، والمفتاح المجاني يجعل نصوصك مادة تدريب يراها بشر';

  @override
  String get aiTemplateGroq => 'سريع، بنماذج مفتوحة';

  @override
  String get aiTemplateLmStudio => 'مثله، وله نافذته الخاصة';

  @override
  String get aiTemplateOllama =>
      'أنت تثبّته وتنزّل نموذجه، والتطبيق يتصل به فقط';

  @override
  String get aiTemplateOpenAi => 'نماذج GPT';

  @override
  String get aiTemplateOpenRouter => 'مفتاح واحد يوصل إلى مزوّدين كثر';

  @override
  String get aiTemplateOther => 'عنوان آخر…';

  @override
  String get aiTemplateOtherHint => 'أي خادم يتّبع صيغة OpenAI';

  @override
  String get aiUnfinishedRetry => 'أعد المحاولة';

  @override
  String aiUnfinishedRow(int count, String why) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عمل: $why',
      many: '$count عملاً: $why',
      few: '$count أعمال: $why',
      two: 'عملان: $why',
      one: 'عمل واحد: $why',
    );
    return '$_temp0';
  }

  @override
  String get aiUnfinishedSkip => 'اتركها';

  @override
  String get aiUnfinishedTitle => 'لم يتمّ';

  @override
  String get aiUnprotectedHolder =>
      'من بيده جهازك مفتوحاً يصرف من المفتاح بأزرار التطبيق، ولا يقرؤه.';

  @override
  String get aiUnprotectedNetwork =>
      'المزوّد الذي في شبكتك يُخاطَب بلا تشفير، فيرى طلباته من يراقب الشبكة.';

  @override
  String get aiUnprotectedProgram =>
      'برنامج يعمل بحسابك على هذا الكمبيوتر يستطيع قراءة المفتاح. يخفّف أثره حدّ صرف عند المزوّد، ومفتاح خاص بهذا التطبيق.';

  @override
  String get aiUnprotectedProvider =>
      'ما يفعله المزوّد بما وصله، وما يفعله المساعد المربوط بما قرأه.';

  @override
  String get aiUnprotectedProviderPhone => 'ما يفعله المزوّد بما وصله.';

  @override
  String get aiUnprotectedTitle => 'ما لا يحميه التطبيق';

  @override
  String get aiWizardAddLocal => 'أضف المزوّد';

  @override
  String get aiWizardAddressBad => 'هذا ليس عنواناً يصلح لمزوّد.';

  @override
  String get aiWizardAddressField => 'العنوان';

  @override
  String get aiWizardAddressFieldPhone => 'عنوان البرنامج في شبكتك';

  @override
  String get aiWizardAddressQuery => 'المفتاح مكانه حقله، لا داخل العنوان.';

  @override
  String get aiWizardAddressTitle => 'العنوان';

  @override
  String get aiWizardAgree => 'أوافق وأضف المزوّد';

  @override
  String get aiWizardBack => 'السابق';

  @override
  String get aiWizardBeforePaste => 'قبل أن تلصقه';

  @override
  String get aiWizardChooseTitle => 'اختر المزوّد';

  @override
  String get aiWizardCloudGroup => 'على الإنترنت، بمفتاح';

  @override
  String get aiWizardDisclosureTitle => 'ما يغادر جهازك';

  @override
  String get aiWizardFeaturesOff =>
      'الميزات تبقى متوقفة بعد هذه الخطوة. تفعّل كل واحدة من إعداداتها.';

  @override
  String get aiWizardKeyCreate => 'أنشئ مفتاحاً من صفحة المفاتيح عند المزوّد.';

  @override
  String get aiWizardKeyField => 'الصق المفتاح';

  @override
  String get aiWizardKeyForeign => 'يبدو أنه مفتاح مزوّد آخر.';

  @override
  String get aiWizardKeyNoteComputer =>
      'يُحفظ مشفَّراً على هذا الكمبيوتر وحده، ولا يُعرض بعد الحفظ. امسح الحافظة بعد اللصق.';

  @override
  String get aiWizardKeyNotePhone =>
      'يُحفظ مشفَّراً على هذا الجوال وحده، ولا يُعرض بعد الحفظ. ولوحة المفاتيح لا تتعلّمه.';

  @override
  String get aiWizardKeyTitle => 'المفتاح';

  @override
  String get aiWizardLocalAlwaysOn =>
      'ليصله جوالك أيضاً، شغّله على جهاز يعمل دائماً وافتحه للشبكة.';

  @override
  String get aiWizardLocalGroup => 'في شبكتي، بلا مفتاح';

  @override
  String get aiWizardLocalInstall =>
      'التطبيق لا يثبّت البرنامج ولا ينزّل نماذجه. ثبّته ونزّل نموذجاً منه أولاً.';

  @override
  String get aiWizardLocalListens =>
      'لا يقبل البرنامج الاتصال إلا من جهازه حتى تفتحه للشبكة من إعداداته.';

  @override
  String get aiWizardLocalOpen =>
      'البرنامج بلا كلمة مرور: كل من في شبكتك يصله حين يُفتح لها.';

  @override
  String get aiWizardLocalPhoneAddress =>
      'اكتب عنوان الجهاز الذي يعمل عليه البرنامج. كلمة localhost تعني الجوال نفسه، فلا تصلح هنا.';

  @override
  String get aiWizardModelsTitle => 'نموذج لكل عمل';

  @override
  String get aiWizardNext => 'التالي';

  @override
  String get aiWizardNoCharge =>
      'لا يُحتسب عليك شيء الآن. كل عمل يبدأ بطلبك، وقبله سطر بكلفته.';

  @override
  String get aiWizardNotSentBody =>
      'الفيديو، والصوت، وعنوان سيرفرك، وما لم تطلبه من مكتبتك.';

  @override
  String get aiWizardNotSentTitle => 'لا يُرسل';

  @override
  String get aiWizardOpenKeys => 'افتح صفحة المفاتيح';

  @override
  String aiWizardPolicyTitle(String name) {
    return 'سياسة $name';
  }

  @override
  String get aiWizardProxyKey => 'مفتاح (فقط إن وضعت وكيلاً أمامه)';

  @override
  String get aiWizardProxyKeyHint => 'اتركه فارغاً';

  @override
  String get aiWizardRecommended => 'موصى به';

  @override
  String get aiWizardRetest => 'أعد الاختبار';

  @override
  String get aiWizardSentBody =>
      'نص المقطع الذي تطلبه مضغوطاً، وعنوانه، واسم قناته ومدته.';

  @override
  String get aiWizardSentTitle => 'يُرسل إلى المزوّد';

  @override
  String aiWizardStep(int step, int total) {
    return 'الخطوة $step من $total';
  }

  @override
  String get aiWizardSubscription =>
      'اشتراك Claude أو ChatGPT لا يشمل مفتاح API. يُنشأ المفتاح من صفحة المطوّرين عند المزوّد، ويُدفع ثمنه بحسب الاستهلاك.';

  @override
  String get aiWizardSubscriptionOnly => 'عندي اشتراك فقط';

  @override
  String get aiWizardTestButton => 'اختبر الاتصال';

  @override
  String get aiWizardTestTitle => 'اختبار الاتصال';

  @override
  String get aiWizardTipLimit =>
      'حدّ صرف عند المزوّد نفسه. سقف التطبيق خط دفاع ثانٍ لا أول.';

  @override
  String get aiWizardTipOwnKey =>
      'مفتاح خاص بهذا التطبيق، لا مفتاح تشاركه أدوات أخرى: إلغاؤه لا يعطّل غيره.';

  @override
  String get aiWizardTipScope => 'أضيق صلاحية يتيحها المزوّد للمفتاح.';

  @override
  String get aiWizardTitle => 'إضافة مزوّد';

  @override
  String get aiWizardTypeModel => 'اسم النموذج';

  @override
  String get aiWizardYouSeeBody =>
      'كل إرسال يُسجَّل في «سجل ما أُرسل»: الوقت والمقطع وعدد التوكن، بلا محتوى.';

  @override
  String get aiWizardYouSeeTitle => 'تراه أنت';

  @override
  String get allDownloadsFinished => 'اكتملت جميع التحميلات';

  @override
  String get allFolders => 'كل المجلدات';

  @override
  String get allPlatforms => 'كل المنصات';

  @override
  String get alreadyInPlaylist => 'موجود في القائمة';

  @override
  String get alreadySubscribed => 'أنت تتابع هذه القناة بالفعل';

  @override
  String get appTitle => 'MeTube Super';

  @override
  String get appearanceAndLanguage => 'المظهر واللغة';

  @override
  String askAbout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count ألف توكن',
      few: 'نحو $count آلاف توكن',
      two: 'نحو ألفي توكن',
      one: 'نحو ألف توكن',
    );
    return '$_temp0';
  }

  @override
  String get askAnother => 'سؤال آخر عن هذا المقطع';

  @override
  String get askAnotherQuestion => 'سؤال آخر';

  @override
  String get askAnswerCopied => 'نُسخ الجواب';

  @override
  String get askClear => 'امسح المحادثة';

  @override
  String get askClipField => 'اسأل هذا المقطع';

  @override
  String get askCost => 'الكلفة';

  @override
  String get askEnterToAsk => 'Enter للسؤال، ولا يُرسل شيء قبله.';

  @override
  String get askFromModel => 'من معرفة النموذج لا من مكتبتك';

  @override
  String get askKeep => 'حفظ المحادثات';

  @override
  String get askKeepHint =>
      'مطفأ: المحادثة تزول حين تغلق المقطع أو البحث. تفعيله يحفظها على هذا الكمبيوتر وحده.';

  @override
  String askLibraryHere(String where) {
    return 'يبحث في مكتبتك على هذا الكمبيوتر، ثم يرسل المقتطفات المطابقة وحدها إلى $where.';
  }

  @override
  String get askLibraryRow => 'اسأل مكتبتك عن هذا';

  @override
  String get askLibraryTitle => 'اسأل مكتبتك';

  @override
  String get askLibraryType => 'اكتب سؤالك بعد علامة ؟';

  @override
  String askLimitsLine(String steps, String thousands) {
    return 'حتى $steps و$thousands ألف توكن للسؤال';
  }

  @override
  String get askModel => 'النموذج';

  @override
  String get askNoModel => 'لا نموذج بعد: اختر واحداً للأسئلة.';

  @override
  String get askNotKept => 'المحادثة لا تُحفظ: تزول حين تغلق المقطع.';

  @override
  String get askNotSent => 'لا يُرسل';

  @override
  String get askNoteCited =>
      'الجواب بشواهد من نصوص مقاطعك، وكل شاهد ينقلك إلى لحظته. وما لا شاهد له يُعلَّم «من معرفة النموذج لا من مكتبتك».';

  @override
  String get askNoteLocal =>
      'البحث يجري على هذا الكمبيوتر، ولا يصل إلى المزوّد إلا المقتطفات المطابقة.';

  @override
  String get askNoteLocalPhone =>
      'البحث يجري على هذا الجوال، ولا يصل إلى المزوّد إلا المقتطفات المطابقة.';

  @override
  String get askNotePrivate =>
      'المقاطع التي في مجلداتك ووسومك الخاصة لا يُرسل منها شيء إلى مزوّد على الإنترنت.';

  @override
  String get askOffHint => 'مطفأة: لا حقل للسؤال، ولا يُرسل شيء.';

  @override
  String askPrivateBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لا شيء من $count مقطع في مجلداتك ووسومك الخاصة.',
      many: 'لا شيء من $count مقطعاً في مجلداتك ووسومك الخاصة.',
      few: 'لا شيء من $count مقاطع في مجلداتك ووسومك الخاصة.',
      two: 'لا شيء من مقطعين في مجلداتك ووسومك الخاصة.',
      one: 'لا شيء من مقطع واحد في مجلداتك ووسومك الخاصة.',
    );
    return '$_temp0';
  }

  @override
  String get askPrivateClip =>
      'هذا المقطع في مجلد أو وسم خاص، فلا يُرسل نصه إلى مزوّد على الإنترنت. أما المزوّد الذي في شبكتك فيمكن سؤاله عنه.';

  @override
  String askPrivateNotSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم يُرسل شيء من $count مقطع خاص.',
      many: 'لم يُرسل شيء من $count مقطعاً خاصاً.',
      few: 'لم يُرسل شيء من $count مقاطع خاصة.',
      two: 'لم يُرسل شيء من المقطعين الخاصين.',
      one: 'لم يُرسل شيء من المقطع الخاص.',
    );
    return '$_temp0';
  }

  @override
  String askSearchOn(String thousands) {
    return 'تابع البحث · نحو $thousands ألف توكن';
  }

  @override
  String get askSends => 'يُرسل';

  @override
  String get askSendsTo => 'إلى';

  @override
  String get askSendsWhat => 'سؤالك، والمقتطفات التي يجدها البحث في مكتبتك.';

  @override
  String get askSources => 'الشواهد';

  @override
  String askStepRead(String n, String of, String at) {
    return 'الخطوة $n من $of · يقرأ ما قيل عند $at';
  }

  @override
  String askStepSearch(String n, String of, String query) {
    return 'الخطوة $n من $of · يبحث عن «$query»';
  }

  @override
  String get askSteps => 'حدّ الخطوات للسؤال';

  @override
  String get askStepsHint =>
      'الخطوة بحث في مكتبتك أو قراءة مقتطف. عند الحد يجيب بما وجد.';

  @override
  String askStepsValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خطوة',
      many: '$count خطوة',
      few: '$count خطوات',
      two: 'خطوتان',
      one: 'خطوة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get askStop => 'أوقف';

  @override
  String askStoppedSteps(String steps) {
    return 'وقف البحث عند حدّ الخطوات ($steps). هذا ما وُجد حتى الآن:';
  }

  @override
  String get askStoppedTokens =>
      'وقف البحث عند حدّ التوكن. هذا ما وُجد حتى الآن:';

  @override
  String get askSwitchHint =>
      'يظهر حقل «اسأل هذا المقطع» في غرفة القراءة، و«اسأل مكتبتك» في البحث (Ctrl+K).';

  @override
  String get askSwitchHintPhone =>
      'يظهر لسان «اسأل» بجانب نص المقطع وملخصه، و«اسأل مكتبتك عن هذا» تحت بحث المكتبة.';

  @override
  String get askTab => 'اسأل';

  @override
  String get askThinking => 'يقرأ المقطع…';

  @override
  String get askTokens => 'حدّ التوكن للسؤال';

  @override
  String get askTokensHint =>
      'يقف عنده ولو لم تنتهِ الخطوات. ويدخل ما يُصرف في استهلاك الشهر وسقفه.';

  @override
  String askTokensUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count توكن',
      many: '$count توكناً',
      few: '$count توكنات',
      two: 'توكنان',
      one: 'توكن واحد',
    );
    return '$_temp0';
  }

  @override
  String askTokensValue(String thousands) {
    return '$thousands ألف توكن';
  }

  @override
  String assistantTranslationSourceLine(
    String assistant,
    String language,
    String date,
  ) {
    return 'ترجمة كتبها $assistant من $language · $date';
  }

  @override
  String audioChannels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قناة',
      many: '$count قناة',
      few: '$count قنوات',
      two: 'قناتان',
      one: 'قناة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get audioMono => 'أحادي';

  @override
  String get audioOnly => 'صوت فقط';

  @override
  String get audioStereo => 'ستيريو';

  @override
  String get authHelper => 'اتركه فارغاً إن كان السيرفر بلا كلمة مرور';

  @override
  String get authentication => 'تسجيل الدخول (اختياري)';

  @override
  String get autoBuilt => 'تلقائية';

  @override
  String get autoCheckUpdates => 'التحقق تلقائياً';

  @override
  String get autoCheckUpdatesHelp =>
      'يبحث عن إصدار جديد في الخلفية مرتين يومياً تقريباً.';

  @override
  String get autoRestoreSuccess =>
      'استُعيدت البيانات من النسخة الاحتياطية بنجاح';

  @override
  String get autoRetry => 'إعادة المحاولة عند عودة الشبكة';

  @override
  String get autoRetryHelp =>
      'إذا فشل تحميل بسبب انقطاع الشبكة أعاده التطبيق تلقائياً حين تعود. أما ما رفضه السيرفر فلا يُعاد، لأن تكراره دون تغيير سيفشل مجدداً.';

  @override
  String get autoSwitchDisabledHint =>
      'التبديل التلقائي مُعطّل، لذا يستخدم التطبيق عنوان السيرفر المحدد في الإعدادات.';

  @override
  String get autoTagsActAfter => 'بعدها';

  @override
  String get autoTagsActAfterHome =>
      'كل مقطع جديد يُصنَّف تلقائياً عند اكتمال تنزيله.';

  @override
  String autoTagsActAfterValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'كل مقطع جديد يُصنَّف تلقائياً عند اكتمال تنزيله، حتى $count مقطع في اليوم.',
      many:
          'كل مقطع جديد يُصنَّف تلقائياً عند اكتمال تنزيله، حتى $count مقطعاً في اليوم.',
      few:
          'كل مقطع جديد يُصنَّف تلقائياً عند اكتمال تنزيله، حتى $count مقاطع في اليوم.',
      two: 'كل مقطع جديد يُصنَّف تلقائياً عند اكتمال تنزيله، حتى مقطعين في اليوم.',
      one: 'كل مقطع جديد يُصنَّف تلقائياً عند اكتمال تنزيله، حتى مقطع واحد في اليوم.',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsActCost => 'الكلفة';

  @override
  String autoTagsActCostValue(String clips, String requests, String tokens) {
    return '$clips في $requests، نحو $tokens توكن.';
  }

  @override
  String get autoTagsActNotSent => 'لا يُرسل';

  @override
  String autoTagsActNotSentValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع في مجلداتك ووسومك الخاصة.',
      many: '$count مقطعاً في مجلداتك ووسومك الخاصة.',
      few: '$count مقاطع في مجلداتك ووسومك الخاصة.',
      two: 'مقطعان في مجلداتك ووسومك الخاصة.',
      one: 'مقطع واحد في مجلداتك ووسومك الخاصة.',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsActSent => 'يُرسل';

  @override
  String get autoTagsActSentValue =>
      'عنوان المقطع وقناته ومنصته ومجلده، ومقتطف من نصه إن وُجد.';

  @override
  String get autoTagsActTitle => 'تفعيل الوسوم التلقائية';

  @override
  String get autoTagsActTo => 'إلى';

  @override
  String get autoTagsActYours => 'وسومك';

  @override
  String get autoTagsActYoursValue =>
      'التي وضعتها بيدك لا تُمسّ، وتتصدّر القائمة.';

  @override
  String get autoTagsApprove => 'صنّفها الآن';

  @override
  String autoTagsBusy(String done, String total) {
    return 'يُصنَّف الآن: $done من $total';
  }

  @override
  String get autoTagsBusyHint =>
      'ما صُنِّف يظهر في المكتبة أولاً بأول. الإيقاف يحفظ ما اكتمل.';

  @override
  String autoTagsClipCost(String tokens) {
    return 'نحو $tokens توكن';
  }

  @override
  String get autoTagsClipNone =>
      'لا وسم تلقائي لهذا المقطع: لم يجد النموذج وسماً بثقة كافية.';

  @override
  String get autoTagsClipNote =>
      'اعتماده يجعله وسمك. وإن أزلته فلن يعود إلى هذا المقطع أبداً.';

  @override
  String autoTagsClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع',
      many: '$count مقطعاً',
      few: '$count مقاطع',
      two: 'مقطعان',
      one: 'مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsCounting => 'يُحسب…';

  @override
  String get autoTagsDelete => 'احذفها';

  @override
  String get autoTagsDeleteHint =>
      'تُمحى من أجهزتك كلها. وإعادتها تعيد كلفة التصنيف.';

  @override
  String get autoTagsDetails => 'وسوم تلقائية';

  @override
  String get autoTagsEmberNote =>
      'تصنيف المكتبة كلها، وكل مقطع جديد، يجري في MeTube Ember على الكمبيوتر. وما يصنّفه يصل هنا بالمزامنة، ولو كان هذا الخيار متوقفاً.';

  @override
  String get autoTagsHere => 'التصنيف من هذا الجوال';

  @override
  String get autoTagsHereHint =>
      'يظهر «صنّف هذا المقطع» في وسوم المقطع، وقبله سطر بكلفته.';

  @override
  String get autoTagsHide => 'أخفِها';

  @override
  String get autoTagsHideHint => 'تبقى محفوظة وتعود عند التفعيل، بلا كلفة.';

  @override
  String get autoTagsInLibrary => 'في مكتبتك';

  @override
  String get autoTagsKeep => 'اعتمده';

  @override
  String get autoTagsListEmpty =>
      'تُبنى القائمة من عناوين مكتبتك حين يبدأ التصنيف.';

  @override
  String get autoTagsListFoot =>
      'إعادة التسمية تسري على كل المقاطع، والاسم القديم يُحفظ مرادفاً فلا يعود وسماً ثانياً.';

  @override
  String get autoTagsListNote =>
      'النموذج يختار منها وحدها، حتى ثلاثة وسوم لكل مقطع.';

  @override
  String get autoTagsListShared => 'واحدة لأجهزتك كلها';

  @override
  String get autoTagsListTitle => 'قائمة الوسوم';

  @override
  String get autoTagsModel => 'النموذج';

  @override
  String get autoTagsModelFirst => 'اختر له نموذجاً أولاً.';

  @override
  String get autoTagsNoModel =>
      'لم يُختر نموذج للوسوم التلقائية. اختره في صفحة المزوّد.';

  @override
  String get autoTagsNotYet => 'لم تُصنَّف المكتبة بعد.';

  @override
  String get autoTagsOffGo => 'أوقف';

  @override
  String get autoTagsOffHint =>
      'متوقفة. تفعيلها يعرض ما يُرسل وكلفته قبل أن يبدأ شيء.';

  @override
  String get autoTagsOffNote =>
      'في الحالين: الوسم الذي اعتمدته صار وسمك ويبقى.';

  @override
  String get autoTagsOffTitle => 'إيقاف الوسوم التلقائية';

  @override
  String get autoTagsOffValue => 'متوقفة';

  @override
  String get autoTagsOnValue => 'مفعّلة';

  @override
  String get autoTagsOtherModel => 'غيّر النموذج';

  @override
  String get autoTagsPause => 'أوقف مؤقتاً';

  @override
  String get autoTagsPaused => 'موقوف مؤقتاً. ما صُنِّف محفوظ.';

  @override
  String get autoTagsRemoveAll => 'أزله من كل المقاطع';

  @override
  String get autoTagsRemoveAllBody =>
      'يخرج من القائمة أيضاً فلا يُعطى ثانيةً. ووسومك أنت لا تُمسّ.';

  @override
  String autoTagsRemoveAllTitle(String name) {
    return 'أتزيل «$name» من كل المقاطع؟';
  }

  @override
  String get autoTagsRemoveOne => 'أزله من هذا المقطع';

  @override
  String get autoTagsRename => 'أعد تسميته';

  @override
  String get autoTagsRenameTitle => 'إعادة تسمية الوسم';

  @override
  String autoTagsRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب',
      many: '$count طلباً',
      few: '$count طلبات',
      two: 'طلبين',
      one: 'طلب واحد',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsResume => 'أكمل';

  @override
  String get autoTagsRetag => 'أعد تصنيف هذا المقطع';

  @override
  String get autoTagsSection => 'تلقائية';

  @override
  String get autoTagsSheetNote =>
      'إعادة التسمية تسري على كل المقاطع في أجهزتك. وإن أزلته فلن يعود إليها أبداً.';

  @override
  String get autoTagsStatus => 'الحالة';

  @override
  String get autoTagsStatusHint =>
      'ما بقي بلا وسم عنوانه مبهم ولا نص له. يُعاد تصنيفه مرة واحدة حين يصله نص.';

  @override
  String get autoTagsSwitchHint =>
      'تُصنَّف مكتبتك بحسب موضوع كل مقطع، ثم كل مقطع جديد عند اكتمال تنزيله. والوسوم التي وضعتها بيدك لا تُمسّ.';

  @override
  String get autoTagsTagLibrary => 'صنّف المكتبة';

  @override
  String get autoTagsTagRest => 'صنّف البقية';

  @override
  String get autoTagsTagThis => 'صنّف هذا المقطع';

  @override
  String autoTagsTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع مصنَّف',
      many: '$count مقطعاً مصنَّفاً',
      few: '$count مقاطع مصنَّفة',
      two: 'مقطعان مصنَّفان',
      one: 'مقطع واحد مصنَّف',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsTagging => 'يُصنَّف…';

  @override
  String get autoTagsTryFive => 'جرّب على خمسة';

  @override
  String autoTagsTryFiveCost(String spent, String rest) {
    return 'الكلفة الفعلية للخمسة: $spent توكن، وبقية المكتبة نحو $rest.';
  }

  @override
  String get autoTagsTryFiveLead =>
      'خمسة مقاطع من مكتبتك بهذا النموذج. انظر هل الوسوم في محلها قبل أن تصنّف البقية.';

  @override
  String get autoTagsTryFiveNone => 'بلا وسم: عنوان مبهم ولا نص له';

  @override
  String get autoTagsTrying => 'يُصنَّف خمسة مقاطع…';

  @override
  String autoTagsUntagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بلا وسم',
      many: '$count بلا وسم',
      few: '$count بلا وسم',
      two: 'اثنان بلا وسم',
      one: 'واحد بلا وسم',
    );
    return '$_temp0';
  }

  @override
  String autoTagsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع جديد ينتظر: تجاوز سقف اليوم.',
      many: '$count مقطعاً جديداً ينتظر: تجاوز سقف اليوم.',
      few: '$count مقاطع جديدة تنتظر: تجاوزت سقف اليوم.',
      two: 'مقطعان جديدان ينتظران: تجاوزا سقف اليوم.',
      one: 'مقطع جديد ينتظر: تجاوز سقف اليوم.',
    );
    return '$_temp0';
  }

  @override
  String get autoUrlSwitching => 'التبديل التلقائي للعنوان';

  @override
  String get autoUrlSwitchingDesc =>
      'يتصل بالعنوان المحلي متى أمكن الوصول إليه، وبالعنوان الخارجي فيما عدا ذلك';

  @override
  String get availability => 'التوفّر';

  @override
  String get availabilityOffline => 'بلا اتصال (نسخة محلية)';

  @override
  String get availabilityServer => 'السيرفر (بث)';

  @override
  String get availableOfflineNow => 'صار متاحاً دون اتصال';

  @override
  String get backgroundDownload => 'جارٍ تحميل الملفات في الخلفية…';

  @override
  String get backupNote =>
      'تشمل النسخة القوائم والوسوم وفهرس المقاطع المتاحة دون اتصال وروابط الأغلفة والإعدادات، ولا تشمل أبداً اسم المستخدم وكلمة المرور، ولا ملفات الوسائط نفسها.';

  @override
  String get backupSettings => 'نسخ جميع البيانات احتياطياً';

  @override
  String get backupSettingsSubtitle =>
      'سبع نسخ مؤرَّخة تتجدد وحدها، استعِد أيّاً منها أو صدّر نسخة لمشاركتها';

  @override
  String backupSuccess(Object path) {
    return 'حُفظت النسخة في: $path';
  }

  @override
  String backupsKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نسخة محفوظة',
      many: '$count نسخة محفوظة',
      few: '$count نسخ محفوظة',
      two: 'نسختان محفوظتان',
      one: 'نسخة واحدة محفوظة',
    );
    return '$_temp0';
  }

  @override
  String get batchCap => 'السقف';

  @override
  String batchCapValue(String tokens) {
    return 'يبقى من سقف هذا الشهر $tokens توكن.';
  }

  @override
  String get batchClips => 'المقاطع';

  @override
  String batchClipsSummary(int all, int work) {
    return '$all هنا. يُلخَّص منها $work.';
  }

  @override
  String batchClipsTranslate(int all, int work) {
    return '$all هنا. يُترجَم منها $work.';
  }

  @override
  String get batchCost => 'الكلفة';

  @override
  String batchCostAmount(String tokens, String amount) {
    return 'نحو $tokens توكن، أي قرابة $amount بحسب جدول أسعارك.';
  }

  @override
  String batchCostValue(String tokens) {
    return 'نحو $tokens توكن.';
  }

  @override
  String batchDone(int done, int total) {
    return 'اكتمل: $done من $total';
  }

  @override
  String batchDoneMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع لم تتمّ: تعذّرت قراءة نصوصها أو رفضها المزوّد.',
      many: '$count مقطعاً لم تتمّ: تعذّرت قراءة نصوصها أو رفضها المزوّد.',
      few: '$count مقاطع لم تتمّ: تعذّرت قراءة نصوصها أو رفضها المزوّد.',
      two: 'مقطعان لم يتمّا: تعذّرت قراءة نصهما أو رفضهما المزوّد.',
      one: 'مقطع واحد لم يتمّ: تعذّرت قراءة نصه أو رفضه المزوّد.',
    );
    return '$_temp0';
  }

  @override
  String get batchDownloadSelected => 'تحميل المحدد';

  @override
  String batchGoSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لخّص $count مقطع',
      many: 'لخّص $count مقطعاً',
      few: 'لخّص $count مقاطع',
      two: 'لخّص مقطعين',
      one: 'لخّص مقطعاً واحداً',
    );
    return '$_temp0';
  }

  @override
  String batchGoTranslate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ترجم $count مقطع',
      many: 'ترجم $count مقطعاً',
      few: 'ترجم $count مقاطع',
      two: 'ترجم مقطعين',
      one: 'ترجم مقطعاً واحداً',
    );
    return '$_temp0';
  }

  @override
  String batchLarge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'هذا العمل فوق 50 ألف توكن، لأنه يشمل $count مقطع.',
      many: 'هذا العمل فوق 50 ألف توكن، لأنه يشمل $count مقطعاً.',
      few: 'هذا العمل فوق 50 ألف توكن، لأنه يشمل $count مقاطع.',
      two: 'هذا العمل فوق 50 ألف توكن، لأنه يشمل مقطعين.',
      one: 'هذا العمل فوق 50 ألف توكن، لأن مقطعه طويل.',
    );
    return '$_temp0';
  }

  @override
  String batchLinePaused(int done, int total) {
    return 'متوقف مؤقتاً: $done من $total';
  }

  @override
  String get batchLinePausedNote => 'ما اكتمل محفوظ، ولا يُحسب شيء حتى تكمل.';

  @override
  String get batchLineRunningNote =>
      'كل مقطع يظهر ناتجه حين يكتمل. وإن أغلقت التطبيق أكمل من هنا عند فتحه.';

  @override
  String batchLineStopped(String why) {
    return 'توقّف: $why';
  }

  @override
  String batchLineSummary(int done, int total) {
    return 'يُلخَّص: $done من $total';
  }

  @override
  String batchLineTranslate(int done, int total) {
    return 'يُترجَم: $done من $total';
  }

  @override
  String get batchLoading => 'جارٍ قراءة القائمة…';

  @override
  String get batchMenu => 'أعمال الذكاء الاصطناعي';

  @override
  String get batchModel => 'النموذج';

  @override
  String get batchNoCap =>
      'لم تضع سقفاً شهرياً، فالدفعة لا يحدّها شيء غير عددها.';

  @override
  String get batchNothing => 'لا مقطع هنا يحتاجه.';

  @override
  String get batchNothingSelected => 'اختر عنصراً واحداً على الأقل';

  @override
  String get batchOpenNote =>
      'يعمل والتطبيق مفتوح. وإن أغلقته استُؤنف من حيث وقف عند فتحه.';

  @override
  String get batchPause => 'أوقف مؤقتاً';

  @override
  String batchProgress(int done, int total) {
    return '$done من $total';
  }

  @override
  String get batchResume => 'أكمل';

  @override
  String get batchRetag => 'أعد تصنيف المقاطع…';

  @override
  String batchRetagBody(int count, String tokens) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُعاد تصنيف $count مقطع بقائمة الوسوم الحالية: نحو $tokens توكن.',
      many:
          'يُعاد تصنيف $count مقطعاً بقائمة الوسوم الحالية: نحو $tokens توكن.',
      few: 'يُعاد تصنيف $count مقاطع بقائمة الوسوم الحالية: نحو $tokens توكن.',
      two: 'يُعاد تصنيف مقطعين بقائمة الوسوم الحالية: نحو $tokens توكن.',
      one: 'يُعاد تصنيف مقطع واحد بقائمة الوسوم الحالية: نحو $tokens توكن.',
    );
    return '$_temp0';
  }

  @override
  String batchRetagDone(int done, int total) {
    return 'أُعيد التصنيف: $done من $total';
  }

  @override
  String get batchRetagGo => 'أعد التصنيف';

  @override
  String get batchRetagKeep =>
      'الوسوم التي وضعتها بيدك لا تُمسّ، وما رفضته منها لا يعود.';

  @override
  String batchRetagLine(int done, int total) {
    return 'يُعاد التصنيف: $done من $total';
  }

  @override
  String get batchRetagOff => 'متوقفة';

  @override
  String batchRetagStopped(int done, int total) {
    return 'توقّف عند $done من $total، وما صُنّف يبقى.';
  }

  @override
  String batchRetagTitle(String where) {
    return 'إعادة تصنيف $where';
  }

  @override
  String get batchRuleCap => 'سقف القاعدة';

  @override
  String get batchRuleCapNote =>
      'عند بلوغه تقف القاعدة وحدها حتى الشهر التالي.';

  @override
  String batchRuleCapValue(String tokens) {
    return '$tokens توكن في الشهر';
  }

  @override
  String get batchRuleCapped => 'بلغت سقفها';

  @override
  String batchRuleCostValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'يُحسب لكل مقطع حين يصل. دخل المجلد $count مقطع في آخر ثلاثين يوماً.',
      many:
          'يُحسب لكل مقطع حين يصل. دخل المجلد $count مقطعاً في آخر ثلاثين يوماً.',
      few:
          'يُحسب لكل مقطع حين يصل. دخل المجلد $count مقاطع في آخر ثلاثين يوماً.',
      two: 'يُحسب لكل مقطع حين يصل. دخل المجلد مقطعان في آخر ثلاثين يوماً.',
      one: 'يُحسب لكل مقطع حين يصل. دخل المجلد مقطع واحد في آخر ثلاثين يوماً.',
      zero: 'يُحسب لكل مقطع حين يصل. لم يدخل المجلد مقطع في آخر ثلاثين يوماً.',
    );
    return '$_temp0';
  }

  @override
  String get batchRuleDay => 'في اليوم';

  @override
  String batchRuleDayValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'داخلة في حدّ العمل التلقائي: حتى $count مقطع في اليوم، وما زاد ينتظر موافقتك.',
      many:
          'داخلة في حدّ العمل التلقائي: حتى $count مقطعاً في اليوم، وما زاد ينتظر موافقتك.',
      few:
          'داخلة في حدّ العمل التلقائي: حتى $count مقاطع في اليوم، وما زاد ينتظر موافقتك.',
      two: 'داخلة في حدّ العمل التلقائي: حتى مقطعين في اليوم، وما زاد ينتظر موافقتك.',
      one: 'داخلة في حدّ العمل التلقائي: حتى مقطع واحد في اليوم، وما زاد ينتظر موافقتك.',
    );
    return '$_temp0';
  }

  @override
  String get batchRuleGo => 'فعّل القاعدة';

  @override
  String get batchRuleMenu => 'لخّص كل جديد في هذا المجلد';

  @override
  String batchRuleTitle(String where) {
    return 'تلخيص كل جديد في $where';
  }

  @override
  String get batchRuleWhen => 'متى';

  @override
  String get batchRuleWhenValue =>
      'كل مقطع جديد يدخل هذا المجلد يُلخَّص حين يصل نصه، بلا سؤال.';

  @override
  String get batchRunningNow => 'يعمل الآن';

  @override
  String get batchSaveToDevice => 'احفظ نسخة على الجهاز';

  @override
  String batchSelectedOf(int selected, int total) {
    return 'حُدِّد $selected من $total';
  }

  @override
  String get batchSetCap => 'ضع سقفاً';

  @override
  String get batchSkipped => 'يُتخطّى';

  @override
  String batchSkippedHad(int count) {
    return '$count لها ملخص أصلاً';
  }

  @override
  String batchSkippedHadLanguage(int count) {
    return '$count بهذه اللغة أصلاً';
  }

  @override
  String batchSkippedNoText(int count) {
    return '$count بلا نص';
  }

  @override
  String get batchSkippedNone => 'لا شيء';

  @override
  String batchSkippedPrivate(int count) {
    return '$count في مجلداتك ووسومك الخاصة';
  }

  @override
  String get batchStop => 'ألغِ الباقي';

  @override
  String get batchSummarise => 'لخّص المقاطع…';

  @override
  String get batchThisVideoOnly => 'تحميل هذا المقطع فقط';

  @override
  String get batchTitle => 'التحميل الدفعي';

  @override
  String batchTitleSummary(String where) {
    return 'تلخيص $where';
  }

  @override
  String batchTitleTranslate(String where, String language) {
    return 'ترجمة $where إلى $language';
  }

  @override
  String get batchTranslate => 'ترجم المقاطع…';

  @override
  String batchTrialDone(int done, int total) {
    return 'اكتملت التجربة: $done من $total';
  }

  @override
  String get batchTrialRest => 'أكمل الباقي…';

  @override
  String get batchTryFive => 'جرّب على خمسة';

  @override
  String batchWhereFolder(String name) {
    return 'مجلد «$name»';
  }

  @override
  String get batchWhereLibrary => 'المكتبة';

  @override
  String batchWhereList(String name) {
    return 'قائمة «$name»';
  }

  @override
  String bitrateKbps(String value) {
    return '$value كيلوبت/ث';
  }

  @override
  String bitrateMbps(String value) {
    return '$value ميغابت/ث';
  }

  @override
  String get builtWith => 'بُني باستخدام';

  @override
  String get cancel => 'إلغاء';

  @override
  String get cancelSaveToDevice => 'إيقاف الحفظ في الجوال';

  @override
  String get changeQuality => 'تغيير الجودة';

  @override
  String get channelNameFolder => 'باسم القناة';

  @override
  String get channelUrl => 'رابط قناة أو قائمة';

  @override
  String get channelUrlHint => 'https://www.youtube.com/@name';

  @override
  String chapterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فصل',
      many: '$count فصلاً',
      few: '$count فصول',
      two: 'فصلان',
      one: 'فصل واحد',
    );
    return '$_temp0';
  }

  @override
  String chapterNumber(int number) {
    return 'الفصل $number';
  }

  @override
  String get chaptersFold => 'إخفاء الفصول';

  @override
  String chaptersFromTranscript(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فصل من نص المقطع',
      many: '$count فصلاً من نص المقطع',
      few: '$count فصول من نص المقطع',
      two: 'فصلان من نص المقطع',
      one: 'فصل واحد من نص المقطع',
    );
    return '$_temp0';
  }

  @override
  String get chaptersShowAll => 'عرض كل الفصول';

  @override
  String get chaptersUnfold => 'إظهار الفصول';

  @override
  String get checkEvery => 'معدّل الفحص';

  @override
  String get checkForUpdates => 'التحقق من التحديثات';

  @override
  String get checkNow => 'افحص الآن';

  @override
  String get checkQueued => 'بدأ الفحص، وسيظهر أي جديد في المكتبة.';

  @override
  String get chooseFolder => 'اختر المجلد';

  @override
  String get chooseOptions => 'خيارات';

  @override
  String get cleaningServer => 'جارٍ تنظيف السيرفر...';

  @override
  String get clear => 'مسح';

  @override
  String get clearLogs => 'مسح السجلّات';

  @override
  String get clearLogsConfirm => 'حذف كل سجلّات التشخيص؟';

  @override
  String get clipboardFound => 'رابط جاهز في الحافظة';

  @override
  String get clipboardLinkReady => 'لصق الرابط';

  @override
  String get closePlayer => 'إغلاق المشغل';

  @override
  String get cloudflareAccess => 'Cloudflare Access (اختياري)';

  @override
  String get cloudflareAccessHelp =>
      'لسيرفر خلف Cloudflare Access وحده: أنشئ رمز خدمة Service Token في Cloudflare Zero Trust، واسمح له بسياسة Service Auth على عنوان هذا السيرفر، ثم الصق قيمتيه هنا. لا تُرسَلان إلا إلى عناوين https المشفّرة.';

  @override
  String get cloudflareBothRequired =>
      'أدخل معرّف العميل وسرّ العميل معاً، أو اتركهما فارغين';

  @override
  String get cloudflareClientId => 'معرّف العميل (Client ID)';

  @override
  String get cloudflareClientSecret => 'سرّ العميل (Client Secret)';

  @override
  String get cloudflareHideSecret => 'إخفاء السرّ';

  @override
  String get cloudflareShowSecret => 'إظهار السرّ';

  @override
  String get cloudflareTokenSaved => 'رمز الخدمة محفوظ';

  @override
  String get columnAdded => 'تاريخ الإضافة';

  @override
  String get columnLength => 'المدة';

  @override
  String get compactView => 'عرض مختصر';

  @override
  String get compatiblePlayback => 'أفضل توافق للتشغيل';

  @override
  String get compatiblePlaybackHelp =>
      'يطلب من السيرفر صيغة H.264/AAC التي تشغّلها كل الهواتف بعتادها مباشرة. وإن أطفأته أتاح لك أعلى دقة، لكن يوتيوب قد يرسل حينها صيغة AV1 فتظهر الصورة مشوّشة على أجهزة كثيرة.';

  @override
  String get completed => 'مكتمل';

  @override
  String get connectionFailed => 'فشل الاتصال';

  @override
  String get connectionSuccessful => 'نجح الاتصال وحُفظت الإعدادات';

  @override
  String get continueAsAudio => 'متابعة بالصوت فقط';

  @override
  String get continueAsAudioBody =>
      'هل تريد متابعة تشغيله صوتاً فقط من اللحظة نفسها؟';

  @override
  String get continueAsAudioNo => 'لا، أوقف';

  @override
  String get continueAsAudioTitle => 'متابعة في الخلفية؟';

  @override
  String get cookies => 'الكوكيز';

  @override
  String get cookiesAbsent => 'السيرفر بلا كوكيز';

  @override
  String get cookiesDelete => 'احذف الكوكيز';

  @override
  String get cookiesDeleteBody =>
      'سيتوقف السيرفر عن استعمالها، وستعود المنصات التي تشترط تسجيل الدخول إلى رفض التحميل.';

  @override
  String get cookiesDeleted => 'حُذفت الكوكيز من السيرفر';

  @override
  String get cookiesHelp =>
      'ثبّت في متصفحك إضافة تصدّر الكوكيز بصيغة Netscape، وصدّر ملفاً لكل منصة، ثم اختر الملفات هنا. سيستعملها السيرفر بعد ذلك في كل تحميل، ويقرر yt-dlp متى يحتاج إليها. وللكوكيز مدة صلاحية، فإذا عاد التحميل إلى الفشل فغالباً حان وقت تصديرها من جديد.';

  @override
  String get cookiesNotNetscape =>
      'لا يحوي أيٌّ من هذه الملفات كوكيز بصيغة Netscape';

  @override
  String get cookiesPresent => 'على السيرفر كوكيز';

  @override
  String get cookiesPrivacy =>
      'يُرسَل الملف إلى سيرفرك مباشرة ولا يُحفظ على هذا الجوال أبداً. ولأنه بمثابة مفتاح لحساباتك، فلا ترفعه إلا إلى سيرفر تملكه.';

  @override
  String get cookiesReplace => 'استبدل ملفات الكوكيز';

  @override
  String get cookiesReplaceNote =>
      'كل رفع جديد يحلّ محل ملف الكوكيز على السيرفر بالكامل، فإن أردت الإبقاء على عدة منصات فاختر ملفاتها كلها معاً في كل مرة، ومنها ما رفعته من قبل. ولاختيار أكثر من ملف، اضغط مطولاً على أول ملف.';

  @override
  String cookiesSentFor(String sites) {
    return 'أُرسلت كوكيز المنصات: $sites';
  }

  @override
  String get cookiesSubtitle => 'للمنصات التي ترفض التحميل بلا تسجيل دخول';

  @override
  String get cookiesTooLarge =>
      'حجم هذا الملف يتجاوز 1 ميغابايت، وهو الحد الأقصى الذي يقبله السيرفر.';

  @override
  String get cookiesUnknown =>
      'إصدار MeTube على سيرفرك لا يتيح معرفة وجود الكوكيز من عدمه';

  @override
  String get cookiesUpload => 'اختر ملفات الكوكيز';

  @override
  String get cookiesUploaded => 'أُرسلت الكوكيز إلى السيرفر';

  @override
  String get cookiesWhat =>
      'بعض المنصات لا تسمح بتحميل المقطع إلا إذا بدا الطلب قادماً من متصفح سُجّل فيه الدخول، وملف الكوكيز المصدَّر من متصفحك يمنح السيرفر هذه الصفة.';

  @override
  String get copiedToClipboard => 'نُسِخ إلى الحافظة';

  @override
  String copyingToPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع إلى الجوال',
      many: '$count مقطعاً إلى الجوال',
      few: '$count مقاطع إلى الجوال',
      two: 'مقطعان إلى الجوال',
      one: 'مقطع واحد إلى الجوال',
      zero: 'لا مقاطع',
    );
    return '$_temp0';
  }

  @override
  String get copyright => '© 2026 ياسر صغير';

  @override
  String get couldNotLoadPlaylist =>
      'تعذّر فتح هذه القائمة. تحقّق من الرابط ومن اتصالك.';

  @override
  String courseAboutHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count ساعة',
      few: 'نحو $count ساعات',
      two: 'نحو ساعتين',
      one: 'نحو ساعة',
    );
    return '$_temp0';
  }

  @override
  String courseAboutMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count دقيقة',
      few: 'نحو $count دقائق',
      two: 'نحو دقيقتين',
      one: 'نحو دقيقة',
    );
    return '$_temp0';
  }

  @override
  String courseBackFolder(String name) {
    return 'المجلد: $name';
  }

  @override
  String courseBackList(String name) {
    return 'القائمة: $name';
  }

  @override
  String get courseBrief => 'موجز';

  @override
  String get courseBriefNotYet => 'الموجز لم يُكتب بعد';

  @override
  String courseCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بطاقة',
      many: '$count بطاقة',
      few: '$count بطاقات',
      two: 'بطاقتان',
      one: 'بطاقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get courseCards => 'بطاقات المراجعة';

  @override
  String get courseCardsNotYet => 'بطاقات المراجعة لم تُكتب بعد';

  @override
  String courseCite(String lesson, String at) {
    return 'الدرس $lesson · $at';
  }

  @override
  String courseCostWith(String thousands, String model) {
    return 'نحو $thousands ألف توكن بنموذج $model.';
  }

  @override
  String get courseExportAnki => 'ملف استيراد إلى Anki';

  @override
  String get courseExportAnkiHint => 'بطاقات المراجعة وحدها';

  @override
  String get courseExportMarkdownHint => 'لكل درس ولحظة رابط إلى موضعه';

  @override
  String get courseExportPdfHint => 'للطباعة أو الحفظ';

  @override
  String get courseFaq => 'أسئلة شائعة';

  @override
  String get courseFaqNotYet => 'الأسئلة الشائعة لم تُكتب بعد';

  @override
  String courseFromSummaries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'من ملخصات $count درس',
      many: 'من ملخصات $count درساً',
      few: 'من ملخصات $count دروس',
      two: 'من ملخصَي درسين',
      one: 'من ملخص درس واحد',
    );
    return '$_temp0';
  }

  @override
  String get courseHideAnswer => 'أخفِ الجواب';

  @override
  String get courseHideEntry => 'أخفِ ملخص الدورة';

  @override
  String get courseIndex => 'الفهرس';

  @override
  String get courseIndexNoteComputer =>
      'يُجمَع الفهرس من ملخصات الدروس على هذا الكمبيوتر: لا يُرسل شيء، ولا كلفة.';

  @override
  String get courseIndexNotePhone =>
      'يُجمَع الفهرس من ملخصات الدروس على هذا الجوال: لا يُرسل شيء، ولا كلفة.';

  @override
  String courseLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count درس',
      many: '$count درساً',
      few: '$count دروس',
      two: 'درسان',
      one: 'درس واحد',
    );
    return '$_temp0';
  }

  @override
  String courseMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count درس بلا ملخص، فلا تدخل الفهرس ولا الأدلة.',
      many: '$count درساً بلا ملخص، فلا تدخل الفهرس ولا الأدلة.',
      few: '$count دروس بلا ملخص، فلا تدخل الفهرس ولا الأدلة.',
      two: 'درسان بلا ملخص، فلا يدخلان الفهرس ولا الأدلة.',
      one: 'درس بلا ملخص، فلا يدخل الفهرس ولا الأدلة.',
    );
    return '$_temp0';
  }

  @override
  String get courseMissingWhere => 'تُلخَّص من الكمبيوتر، أو كل درس من صفحته.';

  @override
  String get courseNeedsProvider =>
      'كتابة الدليل تحتاج مزوّداً. أعدّه من صفحة المزوّد.';

  @override
  String get courseNoSummary => 'بلا ملخص';

  @override
  String get courseNoneBody =>
      'ملخص الدورة يُبنى من ملخصات دروسها. لخّص الدروس أولاً، ثم يُجمع الفهرس وحده بلا كلفة.';

  @override
  String get courseNoneTitle => 'لا ملخصات لهذه الدروس بعد';

  @override
  String get courseNotACourse => 'ليست دورة؟ أخفِ الزر';

  @override
  String coursePrivateLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count درس خاص لا يُرسل منها شيء.',
      many: '$count درساً خاصاً لا يُرسل منها شيء.',
      few: '$count دروس خاصة لا يُرسل منها شيء.',
      two: 'درسان خاصان لا يُرسل منهما شيء.',
      one: 'درس خاص لا يُرسل منه شيء.',
    );
    return '$_temp0';
  }

  @override
  String get courseRewrite => 'أعد الكتابة';

  @override
  String courseRowHint(String summarised, String total) {
    return 'لها ملخص: $summarised من $total';
  }

  @override
  String get courseShowAnswer => 'أظهر الجواب';

  @override
  String get courseShowEntry => 'أظهر ملخص الدورة';

  @override
  String get courseStale => 'أُضيف درس أو لُخّص بعد كتابة هذا.';

  @override
  String get courseStudyGuide => 'دليل مذاكرة';

  @override
  String get courseStudyNotYet => 'دليل المذاكرة لم يُكتب بعد';

  @override
  String get courseSummariseAll => 'لخّص الدروس';

  @override
  String get courseSummariseOne => 'لخّصه';

  @override
  String get courseSummariseThem => 'لخّصها';

  @override
  String courseSummarisedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لها ملخص',
      many: '$count لها ملخص',
      few: '$count لها ملخص',
      two: 'اثنان لهما ملخص',
      one: 'واحد له ملخص',
    );
    return '$_temp0';
  }

  @override
  String get courseTitle => 'ملخص الدورة';

  @override
  String get courseUpdate => 'حدّث';

  @override
  String get courseWrite => 'اكتب';

  @override
  String get courseWriting => 'يكتب… يستغرق بضع ثوانٍ.';

  @override
  String courseWrittenFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُكتب من ملخصات $count درس، ولا يُرسل نص أي درس.',
      many: 'يُكتب من ملخصات $count درساً، ولا يُرسل نص أي درس.',
      few: 'يُكتب من ملخصات $count دروس، ولا يُرسل نص أي درس.',
      two: 'يُكتب من ملخصَي درسين، ولا يُرسل نص أي درس.',
      one: 'يُكتب من ملخص درس واحد، ولا يُرسل نص أي درس.',
    );
    return '$_temp0';
  }

  @override
  String get create => 'إنشاء';

  @override
  String get createPlaylist => 'إنشاء قائمة';

  @override
  String get creator => 'صانع المحتوى';

  @override
  String get defaultQuality => 'جودة الفيديو الافتراضية';

  @override
  String get delete => 'حذف';

  @override
  String get deleteFromServer => 'حذف من السيرفر';

  @override
  String get deleteFromServerConfirm => 'إزالة هذا العنصر من السيرفر؟';

  @override
  String deleteMultipleConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count فيديو؟\n\nستُزال الملفات من جهازك.',
      many: 'حذف $count فيديو؟\n\nستُزال الملفات من جهازك.',
      few: 'حذف $count فيديوهات؟\n\nستُزال الملفات من جهازك.',
      two: 'حذف فيديوين؟\n\nسيُزال الملفان من جهازك.',
      one: 'حذف فيديو واحد؟\n\nسيُزال الملف من جهازك.',
    );
    return '$_temp0';
  }

  @override
  String deletePlaylistConfirm(Object name) {
    return 'حذف «$name»؟';
  }

  @override
  String get deleteSelected => 'حذف المحدد';

  @override
  String get deleteTag => 'حذف الوسم';

  @override
  String deleteTagConfirm(Object tag) {
    return 'حذف الوسم «$tag» من كل العناصر؟ لن تُحذف الفيديوهات نفسها.';
  }

  @override
  String get deleteVideo => 'حذف الفيديو';

  @override
  String deleteVideoConfirm(Object title) {
    return 'حذف «$title»؟\n\nسيُزال الملف من جهازك.';
  }

  @override
  String deletedCount(Object count) {
    return 'حُذف $count';
  }

  @override
  String get deletedFromServer => 'حُذف من السيرفر';

  @override
  String deletedTitle(Object title) {
    return 'تم الحذف: $title';
  }

  @override
  String get deselectAll => 'إلغاء التحديد';

  @override
  String desktopAddLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أضف $count رابط',
      many: 'أضف $count رابطاً',
      few: 'أضف $count روابط',
      two: 'أضف الرابطين',
      one: 'أضف رابطاً واحداً',
      zero: 'لا شيء لإضافته',
    );
    return '$_temp0';
  }

  @override
  String get desktopAddressAdd => 'أضف';

  @override
  String get desktopAddressInUse => 'قيد الاستعمال';

  @override
  String get desktopAddressInvalid => 'ليس عنواناً صالحاً، أو أنه في القائمة';

  @override
  String get desktopAddressNew => 'عنوان جديد، مثل https://metube.example.com';

  @override
  String get desktopAddressStatusNotMeTube => 'ليس سيرفر MeTube';

  @override
  String get desktopAddressStatusOk => 'يستجيب';

  @override
  String get desktopAddressStatusRefused => 'يرفض كلمة المرور';

  @override
  String get desktopAddressStatusUnreachable => 'لا يمكن الوصول إليه';

  @override
  String get desktopAddressTest => 'اختبار';

  @override
  String get desktopAddressUse => 'استعمل';

  @override
  String get desktopAddresses => 'العناوين';

  @override
  String get desktopAddressesHint =>
      'يستعمل التطبيق العنوان الذي تختاره، ولا يبدّله من تلقاء نفسه.';

  @override
  String get desktopAskEachTime => 'اسألني كل مرة';

  @override
  String get desktopAskEachTimeHint => 'يسألك Windows عن المجلد عند كل تنزيل.';

  @override
  String get desktopAssistantAccept => 'اقبل';

  @override
  String desktopAssistantAcceptAll(int count) {
    return 'اقبل ما لا يستبدل شيئاً ($count)';
  }

  @override
  String get desktopAssistantAllow => 'السماح بالقراءة';

  @override
  String get desktopAssistantAllowOff =>
      'متوقف، ولا يستطيع أي مساعد قراءة شيء.';

  @override
  String get desktopAssistantAllowOn =>
      'يعمل والتطبيق مغلق أيضاً، على آخر حال للمكتبة.';

  @override
  String desktopAssistantAskNotice(String assistant) {
    return 'يطلب $assistant موافقتك';
  }

  @override
  String get desktopAssistantAskNoticeAny => 'يطلب مساعدك موافقتك';

  @override
  String desktopAssistantAskNoticeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب تنتظرك في صفحة الربط',
      many: '$count طلباً تنتظرك في صفحة الربط',
      few: '$count طلبات تنتظرك في صفحة الربط',
      two: 'طلبان ينتظرانك في صفحة الربط',
      one: 'طلب واحد ينتظرك في صفحة الربط',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantChange => 'تعديل الاختيار';

  @override
  String get desktopAssistantChoiceShared =>
      'ما دام الربط مفعّلاً، يعرف المساعد أيّ مقاطع نطاق الربط اخترتَها في المكتبة، أو المقطع المفتوح في المشغّل، لتقول له «هذه المقاطع». والمقاطع الخاصة لا تصله أبداً.';

  @override
  String get desktopAssistantChosen => 'مجلدات ووسوم أختارها';

  @override
  String desktopAssistantChosenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع مختار',
      many: '$count مقطعاً مختاراً',
      few: '$count مقاطع مختارة',
      two: 'مقطعان مختاران',
      one: 'مقطع واحد مختار',
      zero: 'لم يُختر مقطع',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantClearLog => 'امسح السجل';

  @override
  String get desktopAssistantClipMissing => 'هذا المقطع لم يعد في مكتبتك.';

  @override
  String get desktopAssistantCodeHint => 'شغّل الأمر المنسوخ في الطرفية';

  @override
  String get desktopAssistantCopyCommand => 'انسخ الأمر';

  @override
  String get desktopAssistantCopySetup => 'انسخ إعداد MCP';

  @override
  String get desktopAssistantDecline => 'ارفض';

  @override
  String desktopAssistantDialogAfter(String name) {
    return 'بعد ذلك أغلق $name كلياً ثم افتحه من جديد.';
  }

  @override
  String desktopAssistantDialogBody(String name) {
    return 'سيُضاف هذا المدخل إلى ملف إعداد $name، وتُحفظ نسخة من الملف قبل تعديله.';
  }

  @override
  String get desktopAssistantDialogFile => 'الملف';

  @override
  String desktopAssistantDialogTitle(String name) {
    return 'ربط $name';
  }

  @override
  String get desktopAssistantEmpty =>
      'لم تختر شيئاً بعد، فالمساعد لا يرى أي مقطع.';

  @override
  String get desktopAssistantFix => 'أصلح الربط';

  @override
  String get desktopAssistantFoot =>
      'المساعد لا يصل إلى إعداداتك، ولا إلى عنوان سيرفرك وكلمة مروره.';

  @override
  String get desktopAssistantFullLog => 'السجل كاملاً';

  @override
  String get desktopAssistantGivenNothing => 'لم يُعطَ شيئاً';

  @override
  String get desktopAssistantGone =>
      'ملف الربط غير موجود في مجلد التطبيق. قد يكون برنامج الحماية أزاله.';

  @override
  String get desktopAssistantGoneHow => 'كيف أعيده';

  @override
  String get desktopAssistantGuide => 'دليل الربط';

  @override
  String get desktopAssistantHint =>
      'يتيح لمساعد مثبّت على هذا الكمبيوتر، مثل Claude، أن يبحث في مكتبتك ويقرأ نصوص مقاطعها، فتسأله عنها بكلامك. للقراءة فقط: لا يحذف ولا ينزّل ولا يغيّر شيئاً. وما يقرؤه المساعد يصل إلى الشركة التي تشغّله.';

  @override
  String get desktopAssistantHintSave =>
      'يتيح لمساعد مثبّت على هذا الكمبيوتر، مثل Claude، أن يبحث في مكتبتك ويقرأ نصوص مقاطعها، وأن يحفظ فيها ما تأذن به. وما يقرؤه المساعد يصل إلى الشركة التي تشغّله.';

  @override
  String get desktopAssistantKeep => 'أبقِ القائم';

  @override
  String desktopAssistantLastContact(String time) {
    return 'آخر اتصال $time';
  }

  @override
  String get desktopAssistantLink => 'اربط';

  @override
  String get desktopAssistantLinked => 'مربوط';

  @override
  String get desktopAssistantLocalModel => 'لنموذج يعمل على جهازك';

  @override
  String get desktopAssistantLogNote =>
      'يُحفظ هنا ما قُرئ ومتى، لا المحتوى ولا ما سُئل عنه.';

  @override
  String desktopAssistantMoved(String name) {
    return 'تحديث التطبيق غيّر مكان ملف الربط، وما زال $name يبحث عنه في المكان القديم.';
  }

  @override
  String get desktopAssistantNever => 'لم يتصل أي مساعد بعد.';

  @override
  String get desktopAssistantNoAnswer => 'تعذّر الرد';

  @override
  String get desktopAssistantNoFolders => 'لا مجلدات في المكتبة بعد.';

  @override
  String get desktopAssistantNoTags => 'لا وسوم بعد.';

  @override
  String get desktopAssistantNotInstalled => 'غير مثبّت على هذا الكمبيوتر';

  @override
  String get desktopAssistantNotLinked => 'غير مربوط';

  @override
  String get desktopAssistantNotWritten =>
      'تعذّرت الكتابة في ملف إعداد المساعد.';

  @override
  String get desktopAssistantOldPlace => 'يبحث عن ملف الربط في مكان قديم';

  @override
  String get desktopAssistantOpenList => 'افتحها';

  @override
  String get desktopAssistantOther => 'مساعد آخر';

  @override
  String get desktopAssistantOtherHint => 'الصق الإعداد فيه بيدك';

  @override
  String get desktopAssistantOutside => 'طلب مقطعاً خارج ما اخترته';

  @override
  String get desktopAssistantPending => 'طلبات تنتظر موافقتك';

  @override
  String desktopAssistantPendingAddTo(String name) {
    return 'إلى قائمة «$name»';
  }

  @override
  String desktopAssistantPendingAlready(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فيها من قبل',
      many: '$count فيها من قبل',
      few: '$count فيها من قبل',
      two: 'اثنان فيها من قبل',
      one: 'واحد فيها من قبل',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingList(String name) {
    return 'قائمة «$name»';
  }

  @override
  String desktopAssistantPendingNewList(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قائمة جديدة · $count مقطع',
      many: 'قائمة جديدة · $count مقطعاً',
      few: 'قائمة جديدة · $count مقاطع',
      two: 'قائمة جديدة · مقطعان',
      one: 'قائمة جديدة · مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingNewTag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'وسم جديد · يُضاف إلى $count مقطع',
      many: 'وسم جديد · يُضاف إلى $count مقطعاً',
      few: 'وسم جديد · يُضاف إلى $count مقاطع',
      two: 'وسم جديد · يُضاف إلى مقطعين',
      one: 'وسم جديد · يُضاف إلى مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantPendingNote =>
      'اضغط السطر لتفتح الطلب بمقاطعه. والطلب ينتظر هنا حتى تقرّر، ولو أُغلق Ember وفُتح.';

  @override
  String desktopAssistantPendingOldList(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قائمة موجودة · $count مقطع جديد',
      many: 'قائمة موجودة · $count مقطعاً جديداً',
      few: 'قائمة موجودة · $count مقاطع جديدة',
      two: 'قائمة موجودة · مقطعان جديدان',
      one: 'قائمة موجودة · مقطع جديد',
      zero: 'قائمة موجودة · كل المقاطع فيها من قبل',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingOldTag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'وسم موجود · يُضاف إلى $count مقطع',
      many: 'وسم موجود · يُضاف إلى $count مقطعاً',
      few: 'وسم موجود · يُضاف إلى $count مقاطع',
      two: 'وسم موجود · يُضاف إلى مقطعين',
      one: 'وسم موجود · يُضاف إلى مقطع واحد',
      zero: 'وسم موجود · كل المقاطع تحمله من قبل',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingSummary(String title) {
    return 'ملخص «$title»';
  }

  @override
  String get desktopAssistantPendingSummaryBusy =>
      'يُلخَّص هنا الآن · ينتظر حتى ينتهي';

  @override
  String get desktopAssistantPendingSummaryNew => 'لا ملخص له بعد';

  @override
  String get desktopAssistantPendingSummaryReplaces =>
      'له ملخص، وهذا يحلّ محلّه';

  @override
  String desktopAssistantPendingTag(String name) {
    return 'وسم «$name»';
  }

  @override
  String desktopAssistantPendingTranslation(String title, String language) {
    return 'ترجمة «$title» إلى $language';
  }

  @override
  String desktopAssistantPendingTranslationLines(
    String count,
    String language,
  ) {
    return 'الأسطر: $count · من $language';
  }

  @override
  String get desktopAssistantPendingTranslationReplaces =>
      'له ترجمة من مساعد، وتحلّ هذه محل ما تغطيه منها';

  @override
  String get desktopAssistantPick => 'اختر مجلدات ووسوماً';

  @override
  String desktopAssistantPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موضع',
      many: '$count موضعاً',
      few: '$count مواضع',
      two: 'موضعان',
      one: 'موضع واحد',
      zero: 'لا مواضع',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantPoint => 'اسمح للمساعد بالإشارة إلى المقاطع';

  @override
  String get desktopAssistantPointOff =>
      'متوقف. يذكر المساعد المقاطع في إجاباته فقط.';

  @override
  String get desktopAssistantPointOn =>
      'يستطيع المساعد أن يأتي بنافذة MeTube Ember إلى المقدّمة، ويُبرز بوهجٍ في مكتبتك المقاطع التي يقصدها. وهو يشير فقط: لا يحذف مقطعاً ولا يغيّره.';

  @override
  String desktopAssistantPointedBy(String assistant) {
    return 'أشار إليها $assistant';
  }

  @override
  String get desktopAssistantPointedByAny => 'أشار إليها مساعدك';

  @override
  String get desktopAssistantPointedClear => 'إزالة';

  @override
  String get desktopAssistantPointedNext => 'المقطع التالي';

  @override
  String desktopAssistantPointedPosition(int at, int count) {
    return '$at من $count';
  }

  @override
  String get desktopAssistantPointedPrevious => 'المقطع السابق';

  @override
  String get desktopAssistantPromptCopied => 'نُسخ البرومبت';

  @override
  String get desktopAssistantPromptCopy => 'انسخ';

  @override
  String get desktopAssistantPromptFind => 'أين قيل؟';

  @override
  String get desktopAssistantPromptFindText =>
      'في مكتبتي في MeTube، أين قيل «اكتب العبارة هنا»؟ أعطني المقاطع وثانية كل موضع.';

  @override
  String get desktopAssistantPromptMake => 'اصنع فيديو بأسلوب مقاطع مختارة';

  @override
  String get desktopAssistantPromptMakeText =>
      'من مكتبتي في MeTube، خذ المقاطع التي اخترتها في MeTube Ember (وإن لم أختر شيئاً، فمن ثلاثة إلى خمسة مقاطع عليها الوسم «اكتب الوسم هنا»)، وادرس أسلوبها معاً ببطاقة الأسلوب المشتركة، ثم من نصوصها ولقطاتها: الافتتاح، وطول المشاهد، والكتابة على الشاشة، والألوان، والإيقاع. ثم اكتب لي خطة فيديو جديد عن «اكتب موضوعك هنا» بهذا الأسلوب: كل مشهد بثوانيه، وما يُقال فيه، وما يُكتب على الشاشة. وإن كانت عندك طرفية كما في Claude Code، فاكتب كود Remotion أو HyperFrames يصنعه، وأوامر ffmpeg اللازمة. الصناعة تجري عندك أنت: MeTube يعطيك المقاطع ولا يصنع الفيديو.';

  @override
  String get desktopAssistantPromptSteps => 'استخلص الخطوات';

  @override
  String get desktopAssistantPromptStepsText =>
      'من مكتبتي في MeTube، خذ الشرح الذي اخترته في MeTube Ember (وإن لم أختر شيئاً، فالمقطع «اكتب اسمه هنا») وجهّزه إن احتاج. اقرأ ما قيل فيه وما كُتب على شاشته، وانظر في لقطاته حيث تظهر كل خطوة، وقرّب النظر حيث الكتابة صغيرة. ثم اكتب خطواته قائمةَ مهام بالترتيب، كلٌّ بثانيته، وانسخ حرفياً كل أمر وإعداد وعنوان ورابط كُتب على الشاشة. وعلّم ما لم تتبيّنه بوضوح بدل أن تخمّنه.';

  @override
  String get desktopAssistantPromptStudy => 'ذاكر السلسلة';

  @override
  String get desktopAssistantPromptStudyText =>
      'من مكتبتي في MeTube، خذ المقاطع التي اخترتها في MeTube Ember سلسلةً واحدة بترتيبها (وإن لم أختر شيئاً، فالمقاطع التي في المجلد أو عليها الوسم «اكتب اسمه هنا»). اقرأ نص كل مقطع كاملاً على أجزاء. واكتب لكل مقطع ملخصاً قصيراً بأهم لحظاته وثوانيها، ثم اكتب للسلسلة كلها عشرة أسئلة أختبر بها نفسي وأجوبتها منفصلة، وبطاقات مراجعة لمصطلحاتها وأفكارها، سطراً على كل وجه. واذكر المقطع والثانية اللذين جاء منهما كل جواب.';

  @override
  String get desktopAssistantPromptStyle => 'حلّل أسلوب مقطع';

  @override
  String get desktopAssistantPromptStyleText =>
      'من مكتبتي في MeTube، خذ المقاطع التي اخترتها في MeTube Ember (وإن لم أختر شيئاً، فالمقطع «اكتب اسمه هنا») وجهّز كلاً منها إن احتاج. اقرأ ما قيل في كل مقطع، وما كُتب على شاشته، وفصوله، وانظر في لقطاته من أوله إلى آخره، واطلب بطاقة أسلوبه لترى القطع والحركة وتوقيت الكلمات والصوت. ثم صِف لي أسلوبها: كيف تفتتح، وطول المشاهد وإيقاع القطع، وشكل الكتابة على الشاشة، والألوان والخطوط، وبناء المقاطع. واختم بوصف قصير أطلب به مقطعاً بالأسلوب نفسه.';

  @override
  String get desktopAssistantPromptSummary => 'لخّصه واحفظ الملخص';

  @override
  String get desktopAssistantPromptSummaryText =>
      'من مكتبتي في MeTube، خذ المقاطع التي اخترتها في MeTube Ember (وإن لم أختر شيئاً، فالمقطع «اكتب اسمه هنا»). واقرأ نص كل مقطع كاملاً على أجزاء، واكتب له ملخصاً من فقرة واحدة، وأهم ما فيه بثوانيه، وما ذُكر فيه من أدوات ومواقع وأشخاص، ثم احفظه في MeTube.';

  @override
  String get desktopAssistantPrompts => 'برومبتات جاهزة';

  @override
  String get desktopAssistantPromptsHint =>
      'اختر المقاطع في المكتبة أو شغّل واحداً، ثم انسخ برومبتاً والصقه في مساعدك، واكتب ما بين «».';

  @override
  String desktopAssistantReach(int shared, int total, int withText) {
    String _temp0 = intl.Intl.pluralLogic(
      shared,
      locale: localeName,
      other: '$shared مقطع',
      many: '$shared مقطعاً',
      few: '$shared مقاطع',
      two: 'مقطعان',
      one: 'مقطع واحد',
      zero: 'لا مقطع',
    );
    return '$_temp0 من $total، منها $withText لها نص يُقرأ.';
  }

  @override
  String get desktopAssistantRead => 'ما قرأه المساعد';

  @override
  String desktopAssistantReadToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قرأ $count مقطع اليوم',
      many: 'قرأ $count مقطعاً اليوم',
      few: 'قرأ $count مقاطع اليوم',
      two: 'قرأ مقطعين اليوم',
      one: 'قرأ مقطعاً واحداً اليوم',
      zero: 'لم يقرأ شيئاً اليوم',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantReferencesList => 'مراجع أسلوب · قائمة';

  @override
  String desktopAssistantReferencesReady(int ready, int count) {
    return 'جاهز $ready من $count';
  }

  @override
  String desktopAssistantReferencesTag(String tag) {
    return 'مراجع أسلوب · الوسم «$tag»';
  }

  @override
  String get desktopAssistantReferencesView => 'اعرض البطاقة المشتركة';

  @override
  String get desktopAssistantRefused =>
      'ملف إعداد المساعد تالف، فلم يُكتب فيه شيء.';

  @override
  String desktopAssistantReplacedSummary(String title) {
    return 'استُبدل ملخص «$title»';
  }

  @override
  String get desktopAssistantRestart =>
      'أعد تشغيل المساعد بعد ربطه. تطبيقات الجوال والمتصفح لا تصل إلى هذا الربط.';

  @override
  String get desktopAssistantRisk =>
      'نص المقطع قد يحمل تعليمات مدسوسة لمساعدك. فإن كانت لمساعدك أدوات أخرى تُخرج بيانات، كالتصفح والبريد، فقد يُحمَل على تسريب ما قرأه من مكتبتك. التطبيق لا يملك منع ذلك: ضيّق ما يراه المساعد، وراجع أدواته.';

  @override
  String get desktopAssistantSave => 'السماح بالحفظ';

  @override
  String get desktopAssistantSaveAddButton => 'أضف';

  @override
  String desktopAssistantSaveAddCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع جديد يُضاف إلى آخر القائمة.',
      many: '$count مقطعاً جديداً يُضاف إلى آخر القائمة.',
      few: '$count مقاطع جديدة تُضاف إلى آخر القائمة.',
      two: 'مقطعان جديدان يُضافان إلى آخر القائمة.',
      one: 'مقطع جديد يُضاف إلى آخر القائمة.',
      zero: 'لم تعلّم شيئاً، فلا يُضاف شيء.',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantSaveAddTitle =>
      'المساعد يريد إضافة مقاطع إلى قائمة';

  @override
  String get desktopAssistantSaveBusy =>
      'يُلخَّص هذا المقطع هنا الآن، فينتظر الطلب حتى ينتهي.';

  @override
  String get desktopAssistantSaveButton => 'احفظ';

  @override
  String get desktopAssistantSaveChanged =>
      'صار لهذا المقطع ملخص، فانظر في الطلب من جديد.';

  @override
  String get desktopAssistantSaveGone => 'حُسم هذا الطلب من قبل.';

  @override
  String get desktopAssistantSaveHasTag => 'عليه الوسم من قبل';

  @override
  String get desktopAssistantSaveInList => 'في القائمة من قبل';

  @override
  String desktopAssistantSaveListCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع، بترتيب المساعد.',
      many: '$count مقطعاً، بترتيب المساعد.',
      few: '$count مقاطع، بترتيب المساعد.',
      two: 'مقطعان، بترتيب المساعد.',
      one: 'مقطع واحد، بترتيب المساعد.',
      zero: 'لم تعلّم شيئاً، فلا تُنشأ قائمة.',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantSaveListTitle => 'المساعد يريد إنشاء قائمة';

  @override
  String get desktopAssistantSaveNever =>
      'لا يحذف ولا ينزّل، ولا يمسّ السيرفر ولا الإعدادات.';

  @override
  String get desktopAssistantSaveNewListNote => 'قائمة جديدة في «القوائم».';

  @override
  String get desktopAssistantSaveNewTagNote =>
      'وسم جديد. يظهر في قائمة الوسوم كأي وسم تضيفه بيدك.';

  @override
  String get desktopAssistantSaveOff => 'متوقف. لا يستطيع المساعد طلب حفظ شيء.';

  @override
  String get desktopAssistantSaveOn =>
      'يطلب المساعد حفظ ملخص كتبه، أو إضافة وسم إلى مقاطع، أو إنشاء قائمة منها. وكل طلب ينتظر موافقتك هنا.';

  @override
  String get desktopAssistantSaveSummaryTitle => 'المساعد يريد حفظ ملخص';

  @override
  String desktopAssistantSaveSummaryWarn(String date) {
    return 'لهذا المقطع ملخص من $date. إن استبدلته بقي القائم نسخةً سابقة، و«تراجع» يعيده.';
  }

  @override
  String desktopAssistantSaveTagCount(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سيُضاف إلى $count مقطع من $total طلبها المساعد.',
      many: 'سيُضاف إلى $count مقطعاً من $total طلبها المساعد.',
      few: 'سيُضاف إلى $count مقاطع من $total طلبها المساعد.',
      two: 'سيُضاف إلى مقطعين من $total طلبها المساعد.',
      one: 'سيُضاف إلى مقطع واحد من $total طلبها المساعد.',
      zero: 'لم تعلّم شيئاً، فلا يُضاف شيء.',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantSaveTagTitle => 'المساعد يريد إضافة وسم';

  @override
  String desktopAssistantSaveTranslationMore(String count) {
    return 'أسطر لم تُعرض هنا: $count';
  }

  @override
  String get desktopAssistantSaveTranslationNote =>
      'تُحفظ بجانب نصوص المقطع الأخرى باسم «ترجمة المساعد»، ويبقى نص المنصة وترجمة المزوّد كما هما.';

  @override
  String get desktopAssistantSaveTranslationTitle => 'المساعد يريد حفظ ترجمة';

  @override
  String desktopAssistantSaveTranslationWarn(String date) {
    return 'لهذا المقطع ترجمة من مساعد بهذه اللغة من $date. تحلّ أسطر هذه محل ما يقابلها منها، ويبقى الباقي.';
  }

  @override
  String desktopAssistantSavedAdded(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُضيف $count مقطع إلى «$name»',
      many: 'أُضيف $count مقطعاً إلى «$name»',
      few: 'أُضيفت $count مقاطع إلى «$name»',
      two: 'أُضيف مقطعان إلى «$name»',
      one: 'أُضيف مقطع واحد إلى «$name»',
      zero: 'لم يُضَف شيء جديد إلى «$name»',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantSavedList(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُنشئت قائمة «$name» · $count مقطع',
      many: 'أُنشئت قائمة «$name» · $count مقطعاً',
      few: 'أُنشئت قائمة «$name» · $count مقاطع',
      two: 'أُنشئت قائمة «$name» · مقطعان',
      one: 'أُنشئت قائمة «$name» · مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantSavedSummary(String title) {
    return 'حُفظ ملخص «$title»';
  }

  @override
  String desktopAssistantSavedTag(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُضيف وسم «$name» إلى $count مقطع',
      many: 'أُضيف وسم «$name» إلى $count مقطعاً',
      few: 'أُضيف وسم «$name» إلى $count مقاطع',
      two: 'أُضيف وسم «$name» إلى مقطعين',
      one: 'أُضيف وسم «$name» إلى مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantSavedTranslation(String title) {
    return 'حُفظت ترجمة «$title»';
  }

  @override
  String get desktopAssistantScope => 'ما يراه المساعد';

  @override
  String get desktopAssistantScopeNote =>
      'ما عدا ذلك لا يراه المساعد، ولا طريق له إليه ولو عرف اسمه.';

  @override
  String get desktopAssistantShared =>
      'إن كان حساب المساعد مشتركاً مع غيرك، فما قرأه المساعد يبقى في سجل محادثاته، ويراه شريكك فيه.';

  @override
  String get desktopAssistantSomeAssistant => 'مساعد';

  @override
  String get desktopAssistantTerminal =>
      'نطاق الربط يحدّد ما تعطيه أدوات MeTube للمساعد، لكنه لا يمنع مساعداً يعمل في الطرفية، مثل Claude Code، من قراءة مجلدات MeTube Ember بصلاحياتك على هذا الكمبيوتر. ما يحميك هناك هو طلبات الإذن التي يعرضها عليك ذلك المساعد.';

  @override
  String get desktopAssistantTitle => 'ربط مساعد (MCP)';

  @override
  String get desktopAssistantToolCard => 'قرأ تفاصيل مقطع';

  @override
  String get desktopAssistantToolChapters => 'قرأ فصول مقطع';

  @override
  String get desktopAssistantToolFind => 'بحث عن مقاطع';

  @override
  String get desktopAssistantToolLocalFetch => 'طلب سحب مقطع من سيرفرك';

  @override
  String get desktopAssistantToolLocalFetchCheck => 'سأل عن حالة سحب المقطع';

  @override
  String get desktopAssistantToolLocalFile => 'سأل عن مكان ملف مقطع';

  @override
  String get desktopAssistantToolOpen => 'فتح مقطعاً في MeTube';

  @override
  String get desktopAssistantToolOther => 'استعمل أداة';

  @override
  String get desktopAssistantToolOverview => 'نظرة عامة على المكتبة';

  @override
  String get desktopAssistantToolPlaylist => 'طلب إنشاء قائمة';

  @override
  String get desktopAssistantToolReferences => 'درس أسلوب مقاطع معاً';

  @override
  String get desktopAssistantToolSelected => 'قرأ المقاطع التي اخترتها';

  @override
  String get desktopAssistantToolShow => 'أشار إلى مقاطع';

  @override
  String get desktopAssistantToolSpoken => 'بحث فيما قيل';

  @override
  String get desktopAssistantToolStyleCard => 'أخذ بطاقة أسلوب مقطع';

  @override
  String get desktopAssistantToolSummary => 'طلب حفظ ملخص';

  @override
  String get desktopAssistantPrepare => 'السماح بتجهيز المقاطع ورؤية لقطاتها';

  @override
  String get desktopAssistantPrepareOff =>
      'متوقف. المساعد يقرأ النصوص الموجودة فقط، ولا يرى صوراً.';

  @override
  String get desktopAssistantPrepareOn =>
      'يطلب المساعد تجهيز مقطع ممّا اخترته: يفرّغ Ember كلامه، ويقرأ ما كُتب على شاشته، وينتقي لقطات منه، ويقيس أسلوبه: القطع والحركة عندها والألوان والصوت. ثم يرى المساعد اللقطات صوراً. ويمكن للمساعد الذي يعمل على الملفات، مثل Claude Code، أن يطلب أيضاً إتاحة مقطع دون اتصال ليعمل على تلك النسخة.';

  @override
  String get desktopAssistantPrepareOpen =>
      'يعمل ما دام Ember مفتوحاً. والمقطع الذي جُهِّز يُقرأ ولو كان Ember مغلقاً.';

  @override
  String get desktopAssistantPrepareLimit =>
      'يرى المساعد لقطات، ورشقات قصيرة عند تغيّر المشهد، وأرقاماً عن الصوت. ولا يسمع الصوت نفسه، ولا يرى الفيديو كاملاً.';

  @override
  String get desktopAssistantPrepareNoSpeech =>
      'التفريغ الصوتي متوقف. فالمقطع الذي لا نص له يصل المساعدَ بلقطاته وما كُتب على شاشته، بلا كلامه.';

  @override
  String get desktopAssistantPrepareAllow => 'اسمح';

  @override
  String get desktopAssistantPrepareDoes => 'يفعل';

  @override
  String get desktopAssistantPrepareDoesText =>
      'يطلب تجهيز مقطع ممّا اخترته. فيسحبه Ember من السيرفر إن لم يكن على هذا الكمبيوتر، ويفرّغ كلامه، ويقرأ ما كُتب على شاشته، وينتقي لقطاته. ويمكن للمساعد الذي يعمل على ملفات هذا الكمبيوتر أن يطلب أيضاً إتاحة مقطع دون اتصال، فتظهر نسخته في التحميلات كغيرها.';

  @override
  String get desktopAssistantPrepareSees => 'يرى';

  @override
  String get desktopAssistantPrepareSeesText =>
      'لقطات من المقطع صوراً مصغّرة، مع نصه. وتصل الشركة التي تشغّل المساعد.';

  @override
  String get desktopAssistantPrepareNotSees => 'لا يرى';

  @override
  String get desktopAssistantPrepareNotSeesText =>
      'ما خرج عن اختيارك. ولا الفيديو نفسه، ولا صوته.';

  @override
  String get desktopAssistantPrepareCost => 'الكلفة';

  @override
  String get desktopAssistantPrepareCostText =>
      'لا شيء في التطبيق. التحليل يجريه المساعد من اشتراكك عنده، والصور تستهلك من حدّه أكثر من النص.';

  @override
  String get desktopAssistantPrepareWhen => 'متى';

  @override
  String get desktopAssistantPrepareWhenText =>
      'يبدأ بطلب المساعد لا بضغطتك، ويعمل ما دام Ember مفتوحاً. وكل تجهيز يُكتب في «ما قرأه المساعد».';

  @override
  String get desktopAssistantPrepareFrames => 'اللقطات';

  @override
  String get desktopAssistantPrepareFramesText =>
      'تُحفظ مؤقتاً على هذا الكمبيوتر، وتُمحى بعد 24 ساعة.';

  @override
  String get desktopAssistantPrepareKnows => 'يعرف';

  @override
  String get desktopAssistantPrepareKnowsText =>
      'عن الصوت: نسبة الصمت فيه ونسبة الكلام، أرقاماً لا صوتاً.';

  @override
  String get desktopAssistantPrepared => 'مقاطع جهّزها المساعد';

  @override
  String get desktopAssistantPreparedErase => 'امسح اللقطات المؤقتة';

  @override
  String get desktopAssistantPreparedNote =>
      'اللقطات مؤقتة: تُمحى بعد 24 ساعة من تجهيزها، ولا تتجاوز 500 ميغابايت. والنص المفرَّغ ونص الشاشة يبقيان في مكتبتك كأي نص.';

  @override
  String get desktopAssistantPreparedWaiting => 'ينتظر دوره';

  @override
  String desktopAssistantPreparedWorking(String step, int percent) {
    return 'يُجهَّز الآن · $step · $percent%';
  }

  @override
  String get desktopAssistantPreparedStepFrames => 'تُؤخذ لقطاته';

  @override
  String get desktopAssistantPreparedStepScreen => 'تُقرأ شاشته';

  @override
  String get desktopAssistantPreparedStepSpeech => 'يُفرَّغ كلامه';

  @override
  String get desktopAssistantPreparedStepStyle => 'يُقاس أسلوبه';

  @override
  String get desktopAssistantPreparedReady => 'جاهز';

  @override
  String desktopAssistantPreparedFrameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لقطة',
      many: '$count لقطة',
      few: '$count لقطات',
      two: 'لقطتان',
      one: 'لقطة واحدة',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPreparedErasedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تُمحى لقطاته بعد $count ساعة',
      many: 'تُمحى لقطاته بعد $count ساعة',
      few: 'تُمحى لقطاته بعد $count ساعات',
      two: 'تُمحى لقطاته بعد ساعتين',
      one: 'تُمحى لقطاته بعد ساعة',
      zero: 'تُمحى لقطاته خلال الساعة',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantPreparedSoundOnly => 'صوت بلا صورة';

  @override
  String desktopAssistantPreparedFailed(String reason) {
    return 'لم يتمّ: $reason';
  }

  @override
  String get desktopAssistantPreparedNoSource =>
      'المقطع ليس على هذا الكمبيوتر ولا على السيرفر';

  @override
  String get desktopAssistantPreparedFetch => 'السيرفر لم يستجب عند سحب المقطع';

  @override
  String get desktopAssistantPreparedStopped => 'أوقفتَه أنت';

  @override
  String get desktopAssistantPreparedStyleCard => 'بطاقة أسلوب';

  @override
  String get desktopAssistantPreparedClosed => 'أُغلق Ember أثناء تجهيزه';

  @override
  String get desktopAssistantPreparedTooMany => 'أكثر من 30 طلباً في ساعة';

  @override
  String get desktopAssistantPreparedViewCard => 'اعرض البطاقة';

  @override
  String get desktopAssistantPreparedStop => 'أوقف';

  @override
  String get desktopAssistantPreparedRetry => 'أعد المحاولة';

  @override
  String get desktopAssistantToolFrames => 'أخذ لقطات';

  @override
  String get desktopAssistantToolPrepare => 'طلب تجهيز مقطع';

  @override
  String get desktopAssistantToolPrepareCheck => 'سأل عن حالة التجهيز';

  @override
  String get desktopAssistantToolTag => 'طلب إضافة وسم';

  @override
  String get desktopAssistantToolTranscript => 'قرأ جزءاً من نص';

  @override
  String get desktopAssistantUnlink => 'ألغِ الربط';

  @override
  String get desktopAssistantUnreadable => 'تتعذّر قراءة ملف إعداده';

  @override
  String get desktopAssistantUseFind =>
      'كل موضع قيلت فيه عبارة في نطاق الربط، بثانيته.';

  @override
  String get desktopAssistantUseMake =>
      'فيديو جديد بأسلوب المقاطع المختارة: يكتب المساعد خطة المشاهد، وفي Claude Code الكود الذي يصنعه. أما MeTube فلا يصنع الفيديو.';

  @override
  String get desktopAssistantUseSteps =>
      'خطوات الشرح قائمةَ مهام، مع الأوامر والروابط المكتوبة على شاشته.';

  @override
  String get desktopAssistantUseStudy =>
      'ملخص كل مقطع مختار، وأسئلة تختبر بها نفسك، وبطاقات مراجعة.';

  @override
  String get desktopAssistantUseStyle =>
      'كيف بُنيت المقاطع المختارة: الافتتاح والقطع والكتابة على الشاشة والألوان والإيقاع.';

  @override
  String get desktopAssistantUseTidy =>
      'رتّب المكتبة: ملخصات محفوظة ووسوم وقوائم، وكل طلب ينتظر موافقتك هنا.';

  @override
  String get desktopAssistantUses => 'ما يمكنك فعله بالربط';

  @override
  String get desktopAssistantUsesLimits =>
      'يقرأ المساعد نصوص المقاطع ونص الشاشة، ويرى اللقطات صوراً، لكنه لا يسمع الصوت ولا يشاهد الفيديو كاملاً. وصناعة فيديو تعني أن يكتب خطة المشاهد، وفي Claude Code كود Remotion أو ffmpeg الذي يعمل على كمبيوترك.';

  @override
  String desktopAssistantWaiting(int count, String assistant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب من $assistant تنتظر موافقتك',
      many: '$count طلباً من $assistant تنتظر موافقتك',
      few: '$count طلبات من $assistant تنتظر موافقتك',
      two: 'طلبان من $assistant ينتظران موافقتك',
      one: 'طلب من $assistant ينتظر موافقتك',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantWaitingAny(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب من مساعدك تنتظر موافقتك',
      many: '$count طلباً من مساعدك تنتظر موافقتك',
      few: '$count طلبات من مساعدك تنتظر موافقتك',
      two: 'طلبان من مساعدك ينتظران موافقتك',
      one: 'طلب من مساعدك ينتظر موافقتك',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantWaitingOpen => 'افتح';

  @override
  String get desktopAssistantWhole => 'المكتبة كلها';

  @override
  String get desktopAssistants => 'المساعدون على هذا الكمبيوتر';

  @override
  String get desktopBack => 'رجوع';

  @override
  String get desktopBackUpNow => 'انسخ الآن';

  @override
  String get desktopBackupHint =>
      'يحتفظ هذا الكمبيوتر بآخر سبع نسخ احتياطية، بين كل نسخة والتي تليها ساعة على الأقل، في مجلده الخاص.';

  @override
  String get desktopBackupsNone => 'لا نسخة بعد';

  @override
  String get desktopBrowserButton => 'زر «إلى Ember» في المتصفح';

  @override
  String get desktopBrowserButtonCopied =>
      'نُسخ الرمز. أنشئ إشارة مرجعية جديدة، والصقه في خانة عنوانها (URL).';

  @override
  String get desktopBrowserButtonCopy => 'انسخ الرمز';

  @override
  String get desktopBrowserButtonFailed =>
      'تعذّر فتح الصفحة؛ انسخ الرمز بدلاً منها.';

  @override
  String get desktopBrowserButtonHint =>
      'زرّ في شريط الإشارات المرجعية: نقرة عليه في صفحة أي مقطع تفتح نافذة الإضافة هنا بالرابط، ولا يُرسَل شيء قبل أن تضغط «إضافة».';

  @override
  String get desktopBrowserButtonName => 'إلى Ember';

  @override
  String get desktopBrowserButtonOpen => 'افتح صفحة الإعداد';

  @override
  String get desktopBrowserPageCopyInstead =>
      'إن لم ينجح السحب، فأنشئ إشارة مرجعية جديدة والصق هذا في خانة عنوانها:';

  @override
  String get desktopBrowserPageDragHint =>
      'اسحبه إلى الشريط؛ النقر عليه هنا لا يفعل شيئاً.';

  @override
  String get desktopBrowserPageStep1 =>
      'أظهر شريط الإشارات المرجعية إن كان مخفياً:';

  @override
  String get desktopBrowserPageStep2 =>
      'اسحب الزر الذي تحت هذا السطر بالفأرة، وأفلته على الشريط.';

  @override
  String get desktopBrowserPageStep3 =>
      'في صفحة أي مقطع انقره، فيفتح MeTube Ember نافذة الإضافة بالرابط. وفي المرة الأولى يسألك المتصفح هل يفتح التطبيق، فاسمح له.';

  @override
  String get desktopBrowserPageTitle => 'أضف زر «إلى Ember» إلى متصفحك';

  @override
  String get desktopChangeFolder => 'تغيير…';

  @override
  String get desktopChannel => 'القناة';

  @override
  String get desktopChannelClips => 'في مكتبتك';

  @override
  String get desktopChannels => 'القنوات';

  @override
  String get desktopChannelsInLibrary => 'قنوات في مكتبتك';

  @override
  String get desktopChapters => 'الفصول';

  @override
  String get desktopCheckAll => 'افحص الكل';

  @override
  String get desktopChooseClip => 'تحديد';

  @override
  String get desktopClearFilters => 'إلغاء التصفية';

  @override
  String get desktopClearFinished => 'إخفاء المنتهية';

  @override
  String get desktopClearSelection => 'إلغاء التحديد';

  @override
  String get desktopCookiesPrivacy =>
      'تُرسَل الملفات إلى سيرفرك مباشرة ولا تُحفظ على هذا الكمبيوتر أبداً. ولأنها بمثابة مفاتيح لحساباتك، فلا ترسلها إلا إلى سيرفر تملكه.';

  @override
  String get desktopCookiesReplaceNote =>
      'كل رفع جديد يحلّ محل ملف الكوكيز على السيرفر بالكامل، فإن أردت الإبقاء على عدة منصات فاختر ملفاتها كلها معاً في كل مرة، ومنها ما رفعته من قبل. ولاختيار أكثر من ملف، اضغط Ctrl أثناء النقر.';

  @override
  String get desktopCopiedLinkAdd => 'إضافة…';

  @override
  String get desktopCopiedLinkTitle => 'أتضيف هذا الرابط إلى السيرفر؟';

  @override
  String get desktopCopyCancelled => 'أُلغي';

  @override
  String get desktopCopyFile => 'نسخ الملف';

  @override
  String get desktopCopyFileFailed => 'تعذّر نسخ الملف';

  @override
  String get desktopCopyFileLarge => 'ملف كبير';

  @override
  String desktopCopyFileLargeMessage(String size) {
    return 'حجم هذا المقطع $size. يُحفظ أولاً في مجلد التنزيل ثم يُنسخ، وكثير من برامج المحادثة يرفض ملفاً بهذا الحجم.';
  }

  @override
  String desktopCopyFileNoSpace(String needed, String free) {
    return 'المساحة على القرص لا تكفي: الملف $needed والمتاح $free';
  }

  @override
  String get desktopCopyFilePreparing =>
      'يُجهَّز الملف للنسخ، وتقدّمه في التنزيلات';

  @override
  String get desktopCopyLink => 'نسخ الرابط';

  @override
  String get desktopCopyOneClip => 'النسخ لمقطع واحد في كل مرة';

  @override
  String get desktopCopyQueued => 'ينتظر دوره';

  @override
  String get desktopCopyQuote => 'انسخ مع الوقت والرابط';

  @override
  String get desktopDefaultQualityHint =>
      'ما تبدأ به كل إضافة، ويبقى تغييره ممكناً لكل رابط.';

  @override
  String desktopDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'حذف $count مقطع من السيرفر؟ تبقى نسخها على هذا الكمبيوتر إن وُجدت.',
      many:
          'حذف $count مقطعاً من السيرفر؟ تبقى نسخها على هذا الكمبيوتر إن وُجدت.',
      few:
          'حذف $count مقاطع من السيرفر؟ تبقى نسخها على هذا الكمبيوتر إن وُجدت.',
      two: 'حذف مقطعين من السيرفر؟ تبقى نسختاهما على هذا الكمبيوتر إن وُجدتا.',
      one: 'حذف مقطع واحد من السيرفر؟ تبقى نسخته على هذا الكمبيوتر إن وُجدت.',
    );
    return '$_temp0';
  }

  @override
  String get desktopDesktopSection => 'سطح المكتب';

  @override
  String get desktopDiscover => 'اكتشف MeTube Ember';

  @override
  String get desktopDiscoverAddLink => 'الصق رابطاً أو اسحبه';

  @override
  String get desktopDiscoverAddLinkLine =>
      'Ctrl+V في أي مكان، أو اسحب الرابط إلى النافذة لتضيفه.';

  @override
  String get desktopDiscoverAdding => 'الإضافة والمشاركة';

  @override
  String get desktopDiscoverAiAsk =>
      'اكتب سؤالاً عن المقطع، ويأتيك الجواب من كلامه مع موضعه.';

  @override
  String get desktopDiscoverAiAssistant =>
      'اسأل Claude Desktop عن مكتبتك كلها، بلا مفتاح API.';

  @override
  String get desktopDiscoverAiKey =>
      'ما سبق يعمل بمفتاح من مزوّد تختاره، أو بنموذج على جهازك. إعداده دقيقتان.';

  @override
  String get desktopDiscoverAiScreen =>
      'الروابط والأوامر المكتوبة على شاشة المقطع، جاهزة للنسخ.';

  @override
  String get desktopDiscoverAiSpeech =>
      'المقطع بلا نص يُفرَّغ على هذا الكمبيوتر، ولا يُرسل شيء.';

  @override
  String get desktopDiscoverAiSummary =>
      'أهم ما قيل في المقطع نقاطاً، وكل نقطة تأخذك إلى لحظتها.';

  @override
  String get desktopDiscoverAiTags =>
      'وسم لكل مقطع من موضوعه، تُبقيه أو تزيله بنقرة.';

  @override
  String get desktopDiscoverAiTranslation =>
      'ترجمة بلغتك فوق الفيديو، لمقطع لا ترجمة له بها.';

  @override
  String get desktopDiscoverBrowser => 'من المتصفح';

  @override
  String get desktopDiscoverBrowserLine =>
      'زر «إلى Ember» في شريط الإشارات المرجعية يفتح نافذة الإضافة بالصفحة التي أنت فيها.';

  @override
  String get desktopDiscoverChapters => 'الفصول';

  @override
  String get desktopDiscoverChaptersLine => 'أقسام المقطع من نصه، في صفحته.';

  @override
  String get desktopDiscoverChoose => 'حدّد عدة مقاطع';

  @override
  String get desktopDiscoverChooseLine =>
      'بالدائرة عند المرور، أو Ctrl أو Shift مع النقر، ثم أضفها إلى قائمة أو احذفها معاً.';

  @override
  String get desktopDiscoverDragOut => 'اسحب مقطعاً إلى الخارج';

  @override
  String get desktopDiscoverDragOutLine => 'إلى مجلد أو برنامج آخر، ملفاً.';

  @override
  String get desktopDiscoverExport => 'صدّر النص';

  @override
  String get desktopDiscoverExportLine =>
      'نصاً، أو ترجمةً بصيغة SRT لمشغّل آخر.';

  @override
  String get desktopDiscoverHint =>
      'كل ما يستطيعه التطبيق، سطراً لكل ميزة، مع اختصاراتها.';

  @override
  String get desktopDiscoverLibrary => 'المكتبة';

  @override
  String get desktopDiscoverListening =>
      'للصوت: غرفة هادئة بغلاف كبير، بملء الشاشة.';

  @override
  String get desktopDiscoverMini => 'النافذة الصغيرة';

  @override
  String get desktopDiscoverMiniLine =>
      'بطاقة صغيرة فوق كل النوافذ، بجانب الساعة.';

  @override
  String get desktopDiscoverPhone => 'مع جوالك';

  @override
  String get desktopDiscoverPhoneLine =>
      'الوسوم والقوائم ومواضع الاستئناف، تُزامَن مع MeTube Super عبر مجلد تختاره.';

  @override
  String get desktopDiscoverReading =>
      'النص مقالةً: انقر جملة لتسمعها من مكانها.';

  @override
  String get desktopDiscoverSaid => 'ما قيل في المقاطع';

  @override
  String get desktopDiscoverSearch => 'ابحث في ما قيل';

  @override
  String get desktopDiscoverSearchLine =>
      'اعثر على المقاطع التي قيلت فيها كلمة، لا في العناوين وحدها.';

  @override
  String get desktopDiscoverShortcutsLine =>
      'كل اختصارات النافذة في ورقة واحدة.';

  @override
  String get desktopDiscoverShow => 'اعرضها';

  @override
  String get desktopDiscoverStatsLine =>
      'المكتبة بالأرقام: حسب الموقع والقناة والشهر.';

  @override
  String get desktopDiscoverSubtitles =>
      'النص على الصورة، والكلمة المنطوقة تضيء.';

  @override
  String get desktopDiscoverTheater => 'صورة أكبر تأخذ مكان اللوحة الجانبية.';

  @override
  String get desktopDiscoverTry => 'جرّبها';

  @override
  String get desktopDiscoverWatching => 'المشاهدة والاستماع';

  @override
  String get desktopDownloadFolder => 'مجلد التنزيل';

  @override
  String get desktopDownloadFolderHint =>
      'ملفاتك الخاصة: تُحفظ هنا، ثم لا يتدخل فيها التطبيق.';

  @override
  String get desktopDownloadTo => 'تنزيل…';

  @override
  String desktopDownloading(int percent) {
    return 'يُنزَّل · $percent٪';
  }

  @override
  String get desktopDownloads => 'التحميلات';

  @override
  String get desktopDownloadsEmpty =>
      'لا شيء قيد التحميل. أضف رابطاً، أو أتِح مقطعاً دون اتصال.';

  @override
  String get desktopDragToReorder => 'اسحب لتغيير الترتيب';

  @override
  String get desktopDropLinks => 'أفلِته لإضافته';

  @override
  String get desktopEmptyLibraryMessage =>
      'أضِف رابطاً فيظهر المقطع هنا بعد أن ينزّله السيرفر.';

  @override
  String get desktopExport => 'تصدير';

  @override
  String get desktopExportForPhone => 'تصدير للجوال';

  @override
  String get desktopExportForPhoneHint =>
      'يحفظ وسوم هذا الكمبيوتر وقوائمه ومواضع الاستئناف ونصوصه في ملفين يستعيدهما الجوال. والاستعادة في الجوال تستبدل وسومه وقوائمه.';

  @override
  String get desktopExportMarkdown => 'نص (Markdown)';

  @override
  String get desktopExportPdf => 'مستند (PDF)';

  @override
  String get desktopExportPhone => 'للجوال (ملف الاستيراد في Super)';

  @override
  String get desktopExportSrt => 'ترجمة (SRT)';

  @override
  String desktopExported(String name) {
    return 'حُفظ $name';
  }

  @override
  String desktopFileReadyToPaste(String name, String size) {
    return 'جاهز للصق: $name · $size';
  }

  @override
  String get desktopFolderUnavailable => 'لا مجلد متاح';

  @override
  String get desktopFolders => 'المجلدات';

  @override
  String get desktopForward => 'تقدّم';

  @override
  String get desktopGlobalShortcut => 'التشغيل والإيقاف من أي تطبيق';

  @override
  String desktopGlobalShortcutHint(String keys) {
    return '$keys يشغّل ويوقف والنافذة خلف البرامج الأخرى.';
  }

  @override
  String desktopGlobalShortcutTaken(String keys) {
    return 'برنامج آخر يستعمل $keys من قبل.';
  }

  @override
  String get desktopHidePanel => 'إخفاء اللوحة الجانبية';

  @override
  String get desktopHintShortcuts =>
      'اضغط ? لترى اختصارات لوحة المفاتيح. المسافة للتشغيل والإيقاف، والسهمان الأيمن والأيسر للتقديم والتأخير.';

  @override
  String get desktopHintShortcutsAction => 'الاختصارات';

  @override
  String get desktopHintTrayBody =>
      'يكمل التشغيل من أيقونته بجانب الساعة. للخروج، انقر الأيقونة بالزر الأيمن.';

  @override
  String get desktopHintTrayTitle => 'ما زال MeTube Ember يعمل';

  @override
  String get desktopHints => 'إظهار التلميحات';

  @override
  String get desktopHintsAgain => 'أعد عرضها';

  @override
  String get desktopHintsHint =>
      'تلميحان قصيران، يظهر كل منهما مرة واحدة: الاختصارات مع أول مقطع، وأيقونة الساعة مع أول إغلاق.';

  @override
  String get desktopImportFromPhone => 'استيراد من الجوال…';

  @override
  String get desktopImportHint =>
      'نسخة احتياطية أو ملف نصوص من MeTube Super أو Lite، تختاره هنا أو تُفلته على النافذة. يُضاف إلى ما هنا ولا يستبدل شيئاً.';

  @override
  String desktopImportedBackup(int tagged, int lists, int positions) {
    return 'أُضيف من الجوال. وسوم: $tagged · قوائم: $lists · مواضع استئناف: $positions';
  }

  @override
  String get desktopImportedNothing => 'لا جديد: كل ما فيها موجود هنا.';

  @override
  String desktopImportedTranscripts(int count) {
    return 'نصوص أُضيفت: $count';
  }

  @override
  String desktopInLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع في مكتبتك',
      many: '$count مقطعاً في مكتبتك',
      few: '$count مقاطع في مكتبتك',
      two: 'مقطعان في مكتبتك',
      one: 'مقطع في مكتبتك',
      zero: 'لا شيء في مكتبتك',
    );
    return '$_temp0';
  }

  @override
  String get desktopKeyAddLink => 'إضافة الرابط المنسوخ';

  @override
  String get desktopKeyFavorite => 'إضافة إلى المفضلة أو إزالة منها';

  @override
  String get desktopKeyFullScreen => 'ملء الشاشة، وفي الصوت غرفة الاستماع';

  @override
  String get desktopKeyMenu => 'قائمة المقطع';

  @override
  String get desktopKeyMini => 'نافذة صغيرة فوق البرامج، والعودة منها';

  @override
  String get desktopKeyPlayPause => 'تشغيل أو إيقاف مؤقت';

  @override
  String get desktopKeyRepeat => 'تغيير التكرار';

  @override
  String get desktopKeySearch => 'البحث في العناوين وما قيل';

  @override
  String get desktopKeySeek => 'رجوع أو تقدّم 10 ثوانٍ';

  @override
  String get desktopKeyShortcuts => 'هذه القائمة';

  @override
  String get desktopKeyVolume =>
      'رفع الصوت أو خفضه، وفي المقاطع القصيرة: السابق أو التالي';

  @override
  String get desktopKeyZoomIn => 'تكبير الواجهة';

  @override
  String get desktopKeyZoomOut => 'تصغير الواجهة';

  @override
  String get desktopKeyZoomReset => 'الواجهة بحجمها المعتاد';

  @override
  String get desktopLanguageSystemHint => 'يتبع لغة Windows.';

  @override
  String desktopLastArrival(String when) {
    return 'آخر وصول $when';
  }

  @override
  String get desktopLess => 'أقل';

  @override
  String get desktopLibraryLoading => 'تُحمَّل المكتبة…';

  @override
  String get desktopLinkCopied => 'نُسخ الرابط';

  @override
  String get desktopLinkDuplicate => 'مكرّر أعلاه';

  @override
  String get desktopLinkInLibrary => 'موجود في مكتبتك';

  @override
  String get desktopLinkPlaylist => 'قائمة تشغيل: اختر مقاطعها';

  @override
  String get desktopLinkReady => 'جاهز';

  @override
  String get desktopLinkUnsupported => 'موقع لا يعرفه التطبيق';

  @override
  String desktopLinksDropped(int limit, int count) {
    return 'تُؤخذ أول $limit رابط فقط، وتُرك الباقي: $count.';
  }

  @override
  String desktopLinksFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رابط',
      many: '$count رابطاً',
      few: '$count روابط',
      two: 'رابطان',
      one: 'رابط واحد',
    );
    return '$_temp0';
  }

  @override
  String get desktopListeningClose => 'إغلاق غرفة الاستماع';

  @override
  String get desktopListeningRoom => 'غرفة الاستماع';

  @override
  String get desktopLocalCopyRemoved => 'أُزيلت النسخة المحلية';

  @override
  String get desktopLogsCopied => 'نُسخ السجل بلا روابط ولا عناوين';

  @override
  String get desktopLogsCopy => 'نسخ';

  @override
  String get desktopLogsSave => 'حفظ في ملف';

  @override
  String get desktopMiniRestore => 'العودة إلى النافذة الكاملة';

  @override
  String get desktopMiniWindow => 'نافذة صغيرة';

  @override
  String get desktopMore => 'المزيد';

  @override
  String get desktopNarrowSidebar => 'تضييق الشريط الجانبي';

  @override
  String get desktopNoChannelNames =>
      'لا يحفظ سيرفرك اسم القناة مع كل مقطع، فلا يُعرف هنا ما نزل منها. لتظهر مقاطعها، تابِعها بمجلد خاص بها: كل ما ينزل في مجلدها يظهر هنا.';

  @override
  String get desktopNoFavoritesMessage => 'ضع قلباً على مقطع فيبقى لك هنا.';

  @override
  String get desktopNoFavoritesTitle => 'لا مفضلة بعد';

  @override
  String get desktopNoMatchMessage => 'ألغِ أحد الاختيارات لترى أكثر.';

  @override
  String get desktopNoMatchTitle => 'لا شيء يطابق هذه التصفية';

  @override
  String get desktopNoOfflineMessage =>
      'اختر «إتاحة دون اتصال» من قائمة مقطع، فيعمل هنا دون السيرفر.';

  @override
  String get desktopNoOfflineTitle => 'لا شيء محفوظ على هذا الكمبيوتر بعد';

  @override
  String get desktopNoServerMessage =>
      'اربط التطبيق بسيرفر MeTube فتظهر مكتبته هنا.';

  @override
  String get desktopNoTags =>
      'لا وسوم بعد. أضف وسماً لأي مقطع من صفحته فيظهر هنا.';

  @override
  String get desktopNoTranscriptTitle => 'لا نص لهذا المقطع';

  @override
  String get desktopNotABackup =>
      'هذا الملف ليس نسخة احتياطية ولا ملف نصوص من MeTube.';

  @override
  String desktopNotWatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لم تشاهدها',
      many: '$count لم تشاهدها',
      few: '$count لم تشاهدها',
      two: 'اثنان لم تشاهدهما',
      one: 'واحد لم تشاهده',
    );
    return '$_temp0';
  }

  @override
  String get desktopNothingPlaying => 'لا شيء قيد التشغيل';

  @override
  String get desktopNothingPlayingHint =>
      'شغّل مقطعاً فيظهر هنا نصه وما يليه وتفاصيله.';

  @override
  String get desktopNoticeSaved => 'حُفظ على هذا الكمبيوتر';

  @override
  String get desktopNotifyArrivalsHint =>
      'إشعار من Windows حين تصل إلى السيرفر مقاطع جديدة من القنوات التي تتابعها.';

  @override
  String get desktopOfferCopiedLinks => 'اعرض عليّ الروابط التي أنسخها';

  @override
  String get desktopOfferCopiedLinksHint =>
      'حين تنسخ رابط مقطع في برنامج آخر، يعرض عليك إشعارٌ إضافته. لا يُنظر إلا في الروابط، ولا يُحفظ منها شيء.';

  @override
  String desktopOfflineCount(int count) {
    return 'دون اتصال: $count';
  }

  @override
  String get desktopOfflineFolder => 'مجلد «دون اتصال»';

  @override
  String get desktopOfflineFolderHint =>
      'نسخ يعرفها التطبيق ويشغّلها دون السيرفر، ويحذفها «إزالة النسخة المحلية».';

  @override
  String desktopOfflineProgress(int percent) {
    return 'دون اتصال · $percent٪';
  }

  @override
  String get desktopOpenChannels => 'افتح القنوات';

  @override
  String get desktopOpenInExplorer => 'فتح في مستكشف الملفات';

  @override
  String get desktopOpenWith => 'فتح بمشغّل آخر…';

  @override
  String get desktopPaletteClose => 'للإغلاق';

  @override
  String get desktopPaletteCommands => 'الأوامر';

  @override
  String get desktopPaletteHint =>
      'ابحث في العناوين وما قيل، أو اكتب > للأوامر';

  @override
  String desktopPaletteList(String name) {
    return 'قائمة: $name';
  }

  @override
  String get desktopPaletteMove => 'للتنقل';

  @override
  String get desktopPaletteOpen => 'للفتح';

  @override
  String get desktopPaletteRecent => 'شُغّل مؤخراً';

  @override
  String get desktopPaletteSaid => 'قيل داخل المقاطع';

  @override
  String get desktopPaletteSave => 'احفظ هذا البحث';

  @override
  String get desktopPaletteSaved => 'البحوث المحفوظة';

  @override
  String desktopPaletteSettings(String section) {
    return 'الإعدادات: $section';
  }

  @override
  String get desktopPaletteTitles => 'العناوين';

  @override
  String get desktopPinned => 'مثبّتة';

  @override
  String get desktopPlayNext => 'تشغيل التالي';

  @override
  String get desktopPlaysNext => 'سيُشغَّل بعد الحالي';

  @override
  String get desktopPullAfter => 'ثم نزّله إلى هذا الكمبيوتر';

  @override
  String get desktopQueueEnd => 'لا شيء بعد هذا المقطع';

  @override
  String desktopQuote(String text, String title, String time, String link) {
    return '«$text»\n— $title، $time\n$link';
  }

  @override
  String get desktopQuoteCopied => 'نُسخ مع وقته ورابطه';

  @override
  String get desktopReadingBack => 'العودة إلى المقطع';

  @override
  String get desktopReadingCloseFind => 'إغلاق البحث';

  @override
  String get desktopReadingFind => 'ابحث في النص';

  @override
  String desktopReadingFound(int at, int count) {
    return '$at من $count';
  }

  @override
  String get desktopReadingHint =>
      'انقر جملة لتسمعها منها · Ctrl+F للبحث عن كلمة · حدِّد لتنسخ مع الوقت';

  @override
  String get desktopReadingNextMatch => 'النتيجة التالية';

  @override
  String get desktopReadingPreviousMatch => 'النتيجة السابقة';

  @override
  String get desktopReadingRoom => 'غرفة القراءة';

  @override
  String get desktopRemoveFromList => 'أزله من القائمة';

  @override
  String get desktopRestore => 'استعادة';

  @override
  String get desktopRestoreBody =>
      'تصبح وسوم هذا الكمبيوتر وقوائمه وإعداداته كما في النسخة، ولا يُمسّ السيرفر.';

  @override
  String get desktopRestoreTitle => 'استعادة هذه النسخة؟';

  @override
  String get desktopRestored => 'استُعيدت النسخة';

  @override
  String get desktopRevealAfterDownload => 'أظهره في المستكشف حين يكتمل';

  @override
  String get desktopRevealAfterDownloadHint =>
      'حين يكتمل تنزيل ملف إلى هذا الكمبيوتر، يُفتح مجلده والملف محدَّد فيه.';

  @override
  String desktopSavedIn(String folder) {
    return 'حُفظ في $folder';
  }

  @override
  String desktopSavedSearchDelete(String name) {
    return 'حذف البحث المحفوظ «$name»؟ لا يتغير شيء في المكتبة.';
  }

  @override
  String get desktopSavedSearchName => 'اسم البحث';

  @override
  String desktopSavingOffline(int percent) {
    return 'يُحفظ دون اتصال · $percent٪';
  }

  @override
  String desktopSavingTo(String folder) {
    return 'يُحفظ في $folder';
  }

  @override
  String get desktopScreenAddLanguage => 'أضف لغة من إعدادات Windows';

  @override
  String get desktopScreenArabicMissing =>
      'قارئ العربية غير مثبت في Windows، فلن يُقرأ النص العربي على الشاشة.';

  @override
  String desktopScreenBusyPercent(int percent) {
    return 'تُقرأ الشاشة · $percent%';
  }

  @override
  String get desktopScreenDelete => 'احذف نص الشاشة';

  @override
  String get desktopScreenDeleteMessage =>
      'يُحذف من هذا الكمبيوتر. والملخص الذي صُنع منه يبقى، ويمكنك قراءة الشاشة من جديد متى شئت.';

  @override
  String get desktopScreenDeleteTitle => 'أتحذف نص الشاشة لهذا المقطع؟';

  @override
  String get desktopScreenFailedFrames => 'تعذّر أخذ لقطات من المقطع.';

  @override
  String get desktopScreenFailedLanguages =>
      'لا لغة قراءة مثبتة في Windows. أضف لغة من إعدادات Windows.';

  @override
  String get desktopScreenFailedReader =>
      'قارئ النص في Windows لم يعمل على هذا الكمبيوتر.';

  @override
  String get desktopScreenFailedTitle => 'لم تتمّ قراءة الشاشة';

  @override
  String get desktopScreenGo => 'اقرأ ما كُتب على الشاشة';

  @override
  String get desktopScreenHint =>
      'يقرأ ما كُتب على الشاشة في المقطع: الشرائح والأوامر والعناوين. ينفع المقاطع التي تشرح بلا كلام. يُقرأ على هذا الكمبيوتر بقارئ Windows نفسه، ولا تُرسل صورة إلى أي مكان.';

  @override
  String get desktopScreenInstalled => 'مثبتة';

  @override
  String get desktopScreenLanguages => 'لغات القراءة المثبتة في Windows';

  @override
  String get desktopScreenLimits =>
      'يقرأ الكتابة ولا يفهم الصورة: رسم بلا كلمات لا يخرج منه شيء.';

  @override
  String get desktopScreenMissing => 'غير مثبتة';

  @override
  String get desktopScreenNoneMessage => 'لم يُقرأ نص في لقطات هذا المقطع.';

  @override
  String get desktopScreenNoneTitle => 'لا كتابة على الشاشة';

  @override
  String get desktopScreenNote =>
      'السطر الذي يجمع العربية واللاتينية قد يختلط ترتيبه. والأوامر والكود تُقرأ بالقارئ الإنجليزي.';

  @override
  String get desktopScreenSaid => 'الكلام';

  @override
  String get desktopScreenShown => 'الشاشة';

  @override
  String desktopScreenSourceLine(String date) {
    return 'نص الشاشة · قُرئ على هذا الكمبيوتر · $date';
  }

  @override
  String get desktopScreenStarted =>
      'بدأت قراءة الشاشة، وحين تنتهي يظهر نصها بجانب النص المفرَّغ تحت «الشاشة».';

  @override
  String get desktopScreenSwitch => 'قراءة نص الشاشة';

  @override
  String get desktopScreenSwitchOff =>
      'متوقفة. تفعيلها لا ينزّل شيئاً: القارئ جزء من Windows.';

  @override
  String get desktopScreenSwitchOn =>
      'تجري عند الطلب لكل مقطع، من نسخته على هذا الكمبيوتر أو من السيرفر مباشرة.';

  @override
  String get desktopScreenTitle => 'نص الشاشة';

  @override
  String get desktopSearch => 'البحث';

  @override
  String get desktopSearchHint => 'ابحث في العناوين وما قيل…';

  @override
  String get desktopSearchSaved => 'حُفظ في الشريط الجانبي';

  @override
  String get desktopSeekBar => 'الموضع في المقطع';

  @override
  String desktopSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع محدد',
      many: '$count مقطعاً محدداً',
      few: '$count مقاطع محددة',
      two: 'مقطعان محددان',
      one: 'مقطع محدد',
    );
    return '$_temp0';
  }

  @override
  String get desktopServerFolders => 'بالمجلدات نفسها التي على السيرفر';

  @override
  String get desktopServerFoldersHint =>
      'مثلاً: المقطع الذي في مجلد «أطفال» على السيرفر يُحفظ في مجلد بالاسم نفسه هنا.';

  @override
  String get desktopServerPartMissing =>
      'السيرفر لا يستجيب، فهذا ما كان فيه آخر مرة.';

  @override
  String get desktopServerVersion => 'نسخة السيرفر';

  @override
  String get desktopSettingsFind => 'ابحث عن أي إعداد';

  @override
  String get desktopSetupAgain => 'إعداد من جديد';

  @override
  String get desktopSetupChooseFile => 'اختر ملفاً…';

  @override
  String get desktopSetupConnect => 'اتصل';

  @override
  String get desktopSetupEnter => 'أدخل العنوان';

  @override
  String get desktopSetupFoundNone =>
      'لم يستجب أي سيرفر MeTube على هذه المنافذ.';

  @override
  String get desktopSetupImport => 'استيراد من الجوال';

  @override
  String get desktopSetupImportHint =>
      'اختر نسخة احتياطية من MeTube Super: يُقترح عنوان سيرفرها هنا، وتُضاف وسومها وقوائمها.';

  @override
  String get desktopSetupLater => 'لاحقاً';

  @override
  String get desktopSetupNeedsPassword => 'يحتاج كلمة مرور';

  @override
  String get desktopSetupNoServer => 'ليس عندك سيرفر؟';

  @override
  String get desktopSetupPorts => 'المنافذ';

  @override
  String get desktopSetupSearch => 'ابحث في شبكتي';

  @override
  String get desktopSetupSearchHint =>
      'يبحث عن MeTube في شبكة هذا الكمبيوتر، حين تنقر فقط.';

  @override
  String desktopSetupSearching(int percent) {
    return 'جارٍ البحث… $percent٪';
  }

  @override
  String get desktopSetupTitle => 'اربط البرنامج بسيرفر MeTube';

  @override
  String get desktopSharedCardColours => 'الألوان';

  @override
  String get desktopSharedCardEachWord => 'كل كلمة';

  @override
  String get desktopSharedCardFirstChange => 'أول تغيّر مشهد';

  @override
  String desktopSharedCardInMost(int count, int of) {
    return 'في $count من $of';
  }

  @override
  String get desktopSharedCardLead =>
      'أرقام المقاطع جنباً إلى جنب، وما اتفقت عليه. ووصف الأسلوب بالكلام يكتبه المساعد منها.';

  @override
  String get desktopSharedCardLinesOnly => 'الجمل فقط';

  @override
  String get desktopSharedCardNoChange => 'لا تغيّر';

  @override
  String desktopSharedCardNotReady(String which) {
    return 'لم يجهز بعد: $which. وتكتمل البطاقة كلما انتهى أحدها.';
  }

  @override
  String get desktopSharedCardNote =>
      '«المشترك» يحسبه Ember: مدى كل رقم وما اتفق عليه أغلب المقاطع. ولا يحكم على الجودة.';

  @override
  String desktopSharedCardPercent(String value) {
    return '$value%';
  }

  @override
  String desktopSharedCardRange(String least, String most) {
    return '$least–$most';
  }

  @override
  String get desktopSharedCardScene => 'متوسط المشهد';

  @override
  String get desktopSharedCardScreen => 'كتابة جديدة في الدقيقة';

  @override
  String desktopSharedCardSeconds(String value) {
    return '$value ث';
  }

  @override
  String get desktopSharedCardShared => 'المشترك';

  @override
  String get desktopSharedCardSpeech => 'الكلام';

  @override
  String get desktopSharedCardTiming => 'توقيت الكلمات';

  @override
  String get desktopSharedCardTitle => 'أسلوب مشترك';

  @override
  String get desktopSharedCardWords => 'كلمة في الثانية';

  @override
  String get desktopShortcutsApp => 'التطبيق';

  @override
  String get desktopShortcutsClip => 'على مقطع محدد';

  @override
  String get desktopShortcutsPlayback => 'التشغيل';

  @override
  String get desktopShortcutsTitle => 'اختصارات لوحة المفاتيح';

  @override
  String get desktopShortcutsWindow => 'النافذة';

  @override
  String get desktopShortsHint =>
      '↑ ↓ أو العجلة للقصير التالي · نقرتان للمفضلة';

  @override
  String get desktopShowInFolder => 'إظهار في المجلد';

  @override
  String get desktopShowPanel => 'إظهار اللوحة الجانبية';

  @override
  String desktopSpeechAboutHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count ساعة',
      many: 'نحو $count ساعة',
      few: 'نحو $count ساعات',
      two: 'نحو ساعتين',
      one: 'نحو ساعة',
    );
    return '$_temp0';
  }

  @override
  String desktopSpeechAboutMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count دقيقة',
      many: 'نحو $count دقيقة',
      few: 'نحو $count دقائق',
      two: 'نحو دقيقتين',
      one: 'نحو دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get desktopSpeechAgain => 'أعد التنزيل';

  @override
  String get desktopSpeechBadFile =>
      'الملف المنزَّل لم يطابق بصمته فحُذف. قد يكون التنزيل انقطع أو عُبث بالملف.';

  @override
  String get desktopSpeechBusy => 'يُفرَّغ الكلام';

  @override
  String desktopSpeechDeleteMessage(String size) {
    return 'يُحذف من هذا الكمبيوتر ($size). والنصوص التي فرّغها تبقى.';
  }

  @override
  String get desktopSpeechDeleteModel => 'احذف النموذج';

  @override
  String desktopSpeechDeleteTitle(String model) {
    return 'أتحذف النموذج $model؟';
  }

  @override
  String get desktopSpeechDiskFull => 'لا مساحة كافية على القرص للنموذج.';

  @override
  String get desktopSpeechDone => 'تمّ تفريغه';

  @override
  String get desktopSpeechDownload => 'نزّله';

  @override
  String get desktopSpeechDownloaded => 'منزَّل';

  @override
  String desktopSpeechEntryQueued(String model, int count) {
    return '$model · $count في الطابور';
  }

  @override
  String desktopSpeechEta(String time) {
    return '$time على هذا الكمبيوتر';
  }

  @override
  String get desktopSpeechFailedAudio =>
      'تعذّرت قراءة صوته من السيرفر أو من الملف.';

  @override
  String get desktopSpeechFailedCrashed => 'توقف المحرك قبل أن يكمل.';

  @override
  String get desktopSpeechFailedEngine =>
      'ملفات المحرك ناقصة أو لا تطابق بصمتها. أعد تنزيل النموذج.';

  @override
  String get desktopSpeechFailedModel =>
      'النموذج ليس على هذا الكمبيوتر. نزّله من صفحة «التفريغ الصوتي».';

  @override
  String get desktopSpeechFailedNoSource =>
      'المقطع ليس على هذا الكمبيوتر، ويتعذّر الوصول إلى السيرفر.';

  @override
  String get desktopSpeechFailedTitle => 'لم يتمّ التفريغ';

  @override
  String get desktopSpeechFetchFailed =>
      'توقف التنزيل. إعادته تُكمل من حيث توقف.';

  @override
  String get desktopSpeechFetchNote =>
      'يُستأنف إن انقطع، ويُتحقق من سلامته قبل استعماله.';

  @override
  String desktopSpeechFetching(String model, String received, String total) {
    return 'يُنزَّل النموذج $model · $received من $total';
  }

  @override
  String get desktopSpeechGo => 'فرّغ الكلام';

  @override
  String get desktopSpeechHeld => 'متوقف ما دام مقطع يُشغَّل';

  @override
  String get desktopSpeechHint =>
      'يحوّل كلام المقطع إلى نص بتوقيته، للمقاطع التي لا نص لها من منصتها، كأغلب مقاطع إنستغرام وتيك توك. يجري على هذا الكمبيوتر، ولا يغادر الصوت جهازك. والنص الناتج يصل جوالك بالمزامنة.';

  @override
  String get desktopSpeechHonest =>
      'الدقة تتفاوت: الفصحى والإنجليزية جيدتان، والعامية والتسجيلات الصاخبة تكثر فيها الأخطاء. فالنص المفرَّغ يصلح للبحث والتلخيص، وقد لا يصلح ترجمةً على الشاشة بلا مراجعة.';

  @override
  String get desktopSpeechModel => 'النموذج';

  @override
  String get desktopSpeechModelAccurate => 'الأدق';

  @override
  String get desktopSpeechModelAccurateHint =>
      'الأقرب إلى ما قيل في العربية ولهجاتها. على جهاز بلا بطاقة رسوميات يستغرق نحو ضعف مدة المقطع.';

  @override
  String get desktopSpeechModelFast => 'الأسرع';

  @override
  String get desktopSpeechModelFastHint =>
      'أسرع بنحو الضعف، وأخطاؤه في العربية أكثر. والإنجليزية فيه جيدة كالأدق.';

  @override
  String get desktopSpeechNoTranscriptMessage => 'منصته لم تقدّم نصاً.';

  @override
  String get desktopSpeechNoticeDone => 'انتهى التفريغ';

  @override
  String desktopSpeechPace(String time) {
    return 'على هذا الكمبيوتر: يستغرق مقطعٌ من عشر دقائق $time، بحساب آخر خمسة مقاطع.';
  }

  @override
  String get desktopSpeechPaceNone =>
      'تُقاس السرعة على هذا الكمبيوتر بعد أول مقطع.';

  @override
  String get desktopSpeechPauseQueue => 'أوقف الطابور';

  @override
  String get desktopSpeechPlace => 'مكان النماذج';

  @override
  String get desktopSpeechQueue => 'الطابور';

  @override
  String get desktopSpeechQueueEmpty => 'لا مقاطع تنتظر.';

  @override
  String get desktopSpeechQueued => 'ينتظر في الطابور';

  @override
  String get desktopSpeechResumeQueue => 'أكمل الطابور';

  @override
  String desktopSpeechRunning(int percent) {
    return 'يُفرَّغ الآن · $percent%';
  }

  @override
  String desktopSpeechRunningLeft(int percent, String time) {
    return 'يُفرَّغ الآن · $percent% · بقي $time';
  }

  @override
  String get desktopSpeechSilentMessage => 'فيه موسيقى أو صمت.';

  @override
  String get desktopSpeechSilentTitle => 'لا كلام في هذا المقطع';

  @override
  String desktopSpeechSourceLine(String model, String date) {
    return 'تفريغ آلي · النموذج $model · $date';
  }

  @override
  String get desktopSpeechSwitch => 'التفريغ على هذا الكمبيوتر';

  @override
  String get desktopSpeechSwitchOff => 'متوقف. تفعيله ينزّل نموذجاً تختاره.';

  @override
  String get desktopSpeechSwitchOn =>
      'لا يعمل إلا والتطبيق مفتوح، ويتنحّى حين تشغّل مقطعاً.';

  @override
  String get desktopSpeechTextDelete => 'احذف التفريغ';

  @override
  String get desktopSpeechTextDeleteMessage =>
      'يُحذف تفريغ كلام هذا المقطع من هذا الكمبيوتر ومن مجلد المزامنة. ويبقى الملخص الذي صُنع منه، ويمكنك تفريغ المقطع من جديد.';

  @override
  String get desktopSpeechTextDeleteTitle => 'أتحذف تفريغ كلام هذا المقطع؟';

  @override
  String get desktopSpeechTitle => 'التفريغ الصوتي';

  @override
  String get desktopSpeechWaiting => 'ينتظر';

  @override
  String get desktopSpeechWhen => 'متى يُفرَّغ';

  @override
  String get desktopSpeechWhenAsked => 'حين أطلبه لمقطع';

  @override
  String get desktopSpeechWhenNew => 'كل مقطع جديد بلا نص';

  @override
  String get desktopSpeechWhenNewHint => 'يدخل الطابور وحده بعد اكتمال تنزيله';

  @override
  String get desktopStartWithWindows => 'التشغيل مع بدء Windows';

  @override
  String get desktopStartWithWindowsHint =>
      'يفتح عند تسجيل الدخول: في الدرج إن كان يستمر في التشغيل هناك، وإلا مصغَّراً.';

  @override
  String get desktopStartWithWindowsRefused =>
      'لم يسمح Windows للتطبيق بالبدء معه.';

  @override
  String get desktopStats => 'إحصاءات المكتبة';

  @override
  String desktopStatsAboutAmount(String amount) {
    return 'نحو $amount';
  }

  @override
  String get desktopStatsAi => 'الذكاء في مكتبتك';

  @override
  String get desktopStatsAiOff => 'الذكاء متوقف';

  @override
  String get desktopStatsAiOffBody =>
      'أُوقفت أعمال الذكاء من الإعدادات، وما صُنع قبل الإيقاف محفوظ.';

  @override
  String get desktopStatsAiOptional => 'ميزات الذكاء الاصطناعي، إن أردتها';

  @override
  String get desktopStatsAiOptionalBody =>
      'لخّص مقاطعك وترجمها وصنّفها بمفتاحك أنت، أو اربط مساعدك بلا مفتاح. اختيارية، والتطبيق كامل بدونها.';

  @override
  String get desktopStatsByChannel => 'حسب القناة';

  @override
  String get desktopStatsByMonth => 'حسب شهر الإضافة';

  @override
  String get desktopStatsBySite => 'حسب المنصة';

  @override
  String get desktopStatsClips => 'المقاطع';

  @override
  String get desktopStatsHint =>
      'ما تحويه المكتبة، وما قد يستحق نظرة. لا يُحذف شيء من هنا.';

  @override
  String desktopStatsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ساعة',
      many: '$count ساعة',
      few: '$count ساعات',
      two: 'ساعتان',
      one: 'ساعة واحدة',
      zero: 'أقل من ساعة',
    );
    return '$_temp0';
  }

  @override
  String get desktopStatsLargest => 'أكبرها:';

  @override
  String desktopStatsLastAt(String at) {
    return 'آخرها عند $at';
  }

  @override
  String get desktopStatsLatest => 'آخرها تشغيلاً:';

  @override
  String get desktopStatsLength => 'المدة';

  @override
  String get desktopStatsLink => 'الإحصاءات';

  @override
  String get desktopStatsNeverPlayed => 'لم تُشغَّل هنا قط';

  @override
  String get desktopStatsNewest => 'أحدثها:';

  @override
  String get desktopStatsNotFinished => 'لم تكملها';

  @override
  String desktopStatsOfClips(int total, int done) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done من $total مقطع',
      many: '$done من $total مقطعاً',
      few: '$done من $total مقاطع',
      two: '$done من مقطعين',
      one: '$done من مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String get desktopStatsOtherChannels => 'قنوات أخرى';

  @override
  String desktopStatsRestCost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count ألف توكن للباقي',
      few: 'نحو $count آلاف توكن للباقي',
      two: 'نحو ألفي توكن للباقي',
      one: 'نحو ألف توكن للباقي',
    );
    return '$_temp0';
  }

  @override
  String get desktopStatsRoom => 'المساحة';

  @override
  String get desktopStatsSummarizeRest => 'لخّص الباقي';

  @override
  String get desktopStatsSummarized => 'لها ملخص';

  @override
  String get desktopStatsTagRest => 'صنّف الباقي';

  @override
  String desktopStatsTaggedLine(int tagged, int untagged) {
    return '$tagged مصنّفة · $untagged بلا وسم';
  }

  @override
  String get desktopStatsThisMonth => 'استهلاك هذا الشهر';

  @override
  String get desktopStatsTopTags => 'أكثر الوسوم';

  @override
  String get desktopStatsUnnamed => 'بلا اسم قناة';

  @override
  String get desktopStatsWithText => 'لها نص';

  @override
  String get desktopStatsWithoutText => 'بلا نص';

  @override
  String get desktopStatsWorthALook => 'قد تستحق نظرة';

  @override
  String desktopStyleCardBursts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رشقة',
      many: '$count رشقة',
      few: '$count رشقات',
      two: 'رشقتان',
      one: 'رشقة واحدة',
    );
    return '$_temp0 عند الافتتاح وأوضح الانتقالات، في كل رشقة 6 لقطات من ثانية واحدة';
  }

  @override
  String get desktopStyleCardBurstsNote =>
      'كل رشقة صورة واحدة تصل المساعد، فيرى انتقالاً من ثلث ثانية لا تراه اللقطات المتفرقة.';

  @override
  String desktopStyleCardChanges(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يتغيّر المشهد $count مرة',
      many: 'يتغيّر المشهد $count مرة',
      few: 'يتغيّر المشهد $count مرات',
      two: 'يتغيّر المشهد مرتين',
      one: 'يتغيّر المشهد مرة',
      zero: 'لا يتغيّر المشهد',
    );
    return '$_temp0 في $seconds ث';
  }

  @override
  String get desktopStyleCardColoursLabel => 'الألوان';

  @override
  String get desktopStyleCardGone => 'مُحيت هذه البطاقة مع لقطات المقطع.';

  @override
  String get desktopStyleCardLead =>
      'هذا ما وصل المساعد عن أسلوب المقطع، أرقاماً وصوراً. حُسب على هذا الكمبيوتر بلا إنترنت.';

  @override
  String get desktopStyleCardLineTimed => 'توقيت الجمل فقط';

  @override
  String get desktopStyleCardMotionLabel => 'الحركة';

  @override
  String desktopStyleCardScenes(
    String average,
    String shortest,
    String longest,
  ) {
    return 'متوسط المشهد $average ث · أقصره $shortest ث وأطوله $longest ث';
  }

  @override
  String get desktopStyleCardScenesLabel => 'المشاهد';

  @override
  String get desktopStyleCardScenesNote =>
      'تغيّر المكان أو الصورة: قطع أو مسح أو تلاشٍ. ولا تُحسب القفزة الصغيرة داخل اللقطة نفسها.';

  @override
  String get desktopStyleCardScreenLabel => 'الكتابة على الشاشة';

  @override
  String desktopStyleCardScreenLines(int lines, String perMinute) {
    String _temp0 = intl.Intl.pluralLogic(
      lines,
      locale: localeName,
      other: '$lines سطر',
      many: '$lines سطراً',
      few: '$lines أسطر',
      two: 'سطران',
      one: 'سطر واحد',
    );
    return '$_temp0 · نحو $perMinute في الدقيقة';
  }

  @override
  String get desktopStyleCardScreenNone => 'لا كتابة على الشاشة';

  @override
  String desktopStyleCardSilence(int percent) {
    return 'صمت $percent%';
  }

  @override
  String get desktopStyleCardSoundLabel => 'الصوت';

  @override
  String get desktopStyleCardSoundNote =>
      'أرقام عن الصوت لا الصوت نفسه. الصمت من علوّ الصوت والكلام من توقيت النص، فقد يزيد مجموعهما على 100%. والموسيقى وإيقاعها لا يُقاسان.';

  @override
  String desktopStyleCardSpeech(int percent) {
    return 'كلام $percent%';
  }

  @override
  String get desktopStyleCardSpeechLabel => 'الكلام';

  @override
  String get desktopStyleCardTitle => 'بطاقة أسلوب';

  @override
  String get desktopStyleCardWordTimed => 'توقيت كل كلمة';

  @override
  String desktopStyleCardWordsRate(String rate) {
    return 'نحو $rate كلمة في الثانية';
  }

  @override
  String get desktopSubtitleOptions => 'خيارات الترجمة';

  @override
  String get desktopSync => 'المزامنة';

  @override
  String get desktopSyncCameBack =>
      'غاب هذا الكمبيوتر أكثر من 90 يوماً، فأُخذت بيانات أجهزتك الأخرى أولاً.';

  @override
  String get desktopSyncChoose => 'اختر مجلداً';

  @override
  String desktopSyncComputer(String name) {
    return 'الكمبيوتر $name';
  }

  @override
  String get desktopSyncFailed =>
      'تعذّرت قراءة مجلد المزامنة، فتأكد أن قرصه موجود.';

  @override
  String get desktopSyncFolder => 'مجلد المزامنة';

  @override
  String get desktopSyncForget => 'انسَ هذا الجهاز';

  @override
  String desktopSyncForgetBody(String device) {
    return 'لن يُقرأ $device بعد الآن، وتُنقل نصوصه إلى مجلد هذا الكمبيوتر أولاً فلا يضيع منها شيء. استعمله لجهاز ضاع أو بِيع.';
  }

  @override
  String desktopSyncFrom(String device, String ago) {
    return 'آخر ما وصل من $device: $ago';
  }

  @override
  String get desktopSyncGuide =>
      'داخل البيت: Syncthing على هذا الكمبيوتر، ومعه على الجوال Syncthing‑Fork (من F-Droid)، يتشاركان مجلداً واحداً، واضبط Syncthing‑Fork على «Wi‑Fi فقط» توفيراً لبطارية الجوال. وعبر السحابة: مجلد برنامج السحابة على هذا الكمبيوتر (OneDrive أو Google Drive أو Dropbox)، ثم FolderSync على الجوال بالمجلد نفسه.';

  @override
  String get desktopSyncHint =>
      'تعكس الوسوم والمفضلة والقوائم ومواضع التوقف والبحوث المحفوظة والنصوص بين هذا الكمبيوتر وجوالك وأجهزتك الأخرى، عبر مجلد يزامنه برنامج تختاره (Syncthing داخل البيت، أو مجلد سحابي). ولا يُرسَل شيء من هنا إلى أي خدمة.';

  @override
  String desktopSyncLast(String ago) {
    return 'آخر مزامنة $ago';
  }

  @override
  String get desktopSyncNoOthers =>
      'لا جهاز آخر في هذا المجلد بعد. شغّل المزامنة في MeTube Super بالمجلد نفسه.';

  @override
  String get desktopSyncNotBackup =>
      'المزامنة ليست نسخاً احتياطياً: تعكس الخطأ كما تعكس الصواب، ونسخك المؤرَّخة تبقى منفصلة عنها.';

  @override
  String get desktopSyncOff => 'متوقفة، ولا يخرج شيء من هذا الكمبيوتر.';

  @override
  String desktopSyncPhone(String name) {
    return 'الجوال $name';
  }

  @override
  String desktopSyncThisComputer(String name) {
    return 'هذا الكمبيوتر: $name';
  }

  @override
  String get desktopSyncTurnOff => 'إيقاف';

  @override
  String get desktopTheater => 'وضع المسرح';

  @override
  String get desktopToThisComputer => 'إلى هذا الكمبيوتر';

  @override
  String get desktopTranscriptFirst => 'اجلب نصّه أولاً';

  @override
  String get desktopTranscriptHint => 'يتبع التشغيل · انقر سطراً ليُشغَّل منه';

  @override
  String get desktopTranscriptsDeleteBody =>
      'تُحذف من هذا الكمبيوتر، ومن أجهزتك الأخرى عند مزامنتها التالية، ولا يعيدها إلا ملف صدّرته.';

  @override
  String get desktopTranscriptsExportHint => 'كلها في ملف واحد يستورده الجوال.';

  @override
  String get desktopTranscriptsHelp =>
      'يحفظ Ember ما يُقال في كل مقطع يوتيوب تضيفه، فيجد البحث (Ctrl+K) ما قيل داخل مقاطعك لا عناوينها وحدها. وتبقى النصوص على هذا الكمبيوتر.';

  @override
  String get desktopTranscriptsImportHint =>
      'ملف نصوص من الجوال، يضيف ما ينقص هنا ولا يحذف شيئاً.';

  @override
  String desktopTranscriptsManageHere(String size) {
    return '$size على هذا الكمبيوتر';
  }

  @override
  String get desktopTranscriptsManageWhereValue =>
      'من هذا الكمبيوتر، ومن أجهزتك الأخرى عند مزامنتها التالية.';

  @override
  String get desktopTrayOnClose => 'يبقى التشغيل في الدرج عند إغلاق النافذة';

  @override
  String get desktopTrayOnCloseHint =>
      'إغلاق النافذة يُبقي الصوت شغالاً، والخروج من الأيقونة بجانب الساعة.';

  @override
  String get desktopTrayOpen => 'فتح MeTube Ember';

  @override
  String get desktopTrayQuit => 'خروج';

  @override
  String get desktopUiSize => 'حجم الواجهة';

  @override
  String desktopUiSizeHint(String bigger, String smaller, String reset) {
    return 'يتغيّر من أي مكان بـ$bigger و$smaller، ويعود إلى 100% بـ$reset.';
  }

  @override
  String get desktopUiSizeTooLarge => 'لا تتسع له هذه الشاشة';

  @override
  String get desktopUpdateInstall => 'ثبّته وأعد التشغيل';

  @override
  String get desktopUpdateRestartHint =>
      'يُغلَق Ember ويثبّت التحديث ثم يُفتح من جديد، وتبقى إعداداتك ومكتبتك كما هي.';

  @override
  String get desktopViewCompact => 'مختصر';

  @override
  String get desktopViewTable => 'جدول';

  @override
  String get desktopVolume => 'مستوى الصوت';

  @override
  String desktopVolumeLevel(int percent) {
    return 'الصوت $percent٪';
  }

  @override
  String get desktopWhatsNewAllFeatures => 'وكل مزايا Ember';

  @override
  String get desktopWidenSidebar => 'توسيع الشريط الجانبي';

  @override
  String get desktopWindowClose => 'إغلاق';

  @override
  String get desktopWindowMaximize => 'تكبير';

  @override
  String get desktopWindowMinimize => 'تصغير';

  @override
  String get desktopWindowRestore => 'استعادة الحجم';

  @override
  String get desktopZoomChange => 'غيّره';

  @override
  String desktopZoomLowered(String percent) {
    return 'صُغّرت الواجهة إلى $percent لتتسع لهذه الشاشة.';
  }

  @override
  String get details => 'التفاصيل';

  @override
  String get developer => 'المطور';

  @override
  String get developerName => 'ياسر صغير';

  @override
  String get diagnosticLogs => 'سجلّات التشخيص';

  @override
  String get diagnosticLogsSubtitle =>
      'عرض السجلّات والبحث فيها ومشاركتها، بعد إخفاء البيانات الحساسة';

  @override
  String get disclaimer => 'إخلاء مسؤولية';

  @override
  String get disclaimerText =>
      'يتصل هذا التطبيق بسيرفر MeTube، والمطوّر غير مسؤول عن طريقة استخدامه. يُرجى احترام حقوق النشر وشروط استخدام منصات المحتوى.';

  @override
  String get dismiss => 'تجاهل';

  @override
  String get done => 'تم';

  @override
  String get download => 'تنزيل';

  @override
  String get downloadComplete => 'اكتمل التحميل';

  @override
  String get downloadCompleteTitle => 'اكتمل';

  @override
  String get downloadDate => 'تاريخ التحميل';

  @override
  String get downloadFailed => 'فشل التحميل';

  @override
  String get downloadFailedTitle => 'فشل التنزيل';

  @override
  String get downloadNow => 'تحميل';

  @override
  String get downloadStarted => 'بدأ التحميل…';

  @override
  String downloadStartedQuality(Object quality) {
    return 'بدأ التحميل · $quality';
  }

  @override
  String get downloading => 'جارٍ التحميل…';

  @override
  String get downloadingTitle => 'جارٍ التنزيل';

  @override
  String get editSubscription => 'تعديل';

  @override
  String get emptyFilteredMessage => 'أزل مرشّحاً من الأعلى لترى مكتبتك كلها.';

  @override
  String get emptyFilteredTitle => 'لا شيء بهذه المرشّحات';

  @override
  String get emptyLibraryMessage => 'أضِف رابط فيديو، أو اسحب للتحديث.';

  @override
  String get emptyOfflineMessage =>
      'اختر «إتاحة دون اتصال» من قائمة مقطع، فيعمل هنا دون السيرفر.';

  @override
  String get emptyOfflineTitle => 'لا شيء محفوظ على هذا الجوال بعد';

  @override
  String get emptyPlaylist => 'قائمة فارغة';

  @override
  String get emptyPlaylistMessage => 'أضِف فيديوهات من المكتبة';

  @override
  String get endpointUrl => 'عنوان السيرفر الخارجي';

  @override
  String get enterFullscreen => 'ملء الشاشة';

  @override
  String get errAccessRejected => 'رفض Cloudflare معرّف العميل أو سرّ العميل';

  @override
  String get errAuth => 'اسم المستخدم أو كلمة المرور خاطئة';

  @override
  String get errFileGone =>
      'الملف لم يعد على السيرفر. أعد المحاولة لتحميله من جديد.';

  @override
  String get errNetwork => 'تعذر الوصول للسيرفر';

  @override
  String get errNoApi =>
      'العنوان يستجيب، لكن لا تعمل عليه واجهة MeTube البرمجية';

  @override
  String get errNotMeTube => 'هذا العنوان ليس سيرفر MeTube';

  @override
  String get errPlatformBlocked =>
      'المنصة تطلب تسجيل الدخول، وعلى مدير السيرفر تحديث الكوكيز';

  @override
  String get errPlatformBlockedCookies =>
      'المنصة تطلب تسجيل الدخول. ارفع ملف كوكيز من الإعدادات ← الكوكيز';

  @override
  String get errPollTimeout => 'تأخّر ردّ السيرفر، فأعد المحاولة.';

  @override
  String errServer(Object message) {
    return 'خطأ من السيرفر: $message';
  }

  @override
  String errorGeneric(Object message) {
    return 'خطأ: $message';
  }

  @override
  String get every30Minutes => 'كل نصف ساعة';

  @override
  String everyHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count ساعة',
      few: 'كل $count ساعات',
      two: 'كل ساعتين',
      one: 'كل ساعة',
    );
    return '$_temp0';
  }

  @override
  String get exitFullscreen => 'خروج من ملء الشاشة';

  @override
  String get exportShare => 'تصدير ومشاركة';

  @override
  String get exportShareSubtitle =>
      'نسخة مؤرَّخة لإرسالها أو حفظها في مكان آخر';

  @override
  String get externalNetworkDesc =>
      'إن تعذّر الوصول إلى العنوان المحلي، جرّب التطبيق العناوين أدناه بالترتيب من الأعلى، واتصل بأول عنوان يستجيب.';

  @override
  String get externalNetworkSection => 'شبكة خارجية';

  @override
  String get externalPlayerShort => 'مشغل خارجي';

  @override
  String get failed => 'فشل';

  @override
  String get failedToLoadPlaylist => 'تعذّر فتح القائمة';

  @override
  String get favorites => 'المفضلة';

  @override
  String get file => 'الملف';

  @override
  String get fileName => 'اسم الملف';

  @override
  String get fileSize => 'حجم الملف';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterAudio => 'صوت';

  @override
  String get filterOffline => 'بلا اتصال';

  @override
  String get filterServer => 'السيرفر';

  @override
  String get filterVideo => 'فيديو';

  @override
  String get filtersOn => 'مرشّحات مفعّلة';

  @override
  String get folder => 'المجلد';

  @override
  String get foldersDisabled =>
      'هذا السيرفر لا يسمح بالمجلدات: الخيار CUSTOM_DIRS مطفأ في إعداداته.';

  @override
  String get foldersHelp =>
      'يُنشأ المجلد على السيرفر داخل التنزيلات، ويُحفظ المقطع فيه مباشرة، فتراه في مشاركة الشبكة وفي أي برنامج آخر. اتركه «بلا مجلد» فلا يتغير شيء. ولتعمل المجلدات يحتاج السيرفر أمرين: أن يكون CUSTOM_DIRS مفعّلاً، وهو الافتراضي في MeTube، وألا يكون في YTDL_OPTIONS المفتاح outtmpl، لأنه يحفظ كل ملف أعلى التنزيلات أياً كان المجلد المختار. ولتسمية الملفات بطريقتك استعمل OUTPUT_TEMPLATE بدلاً منه. دليل الإعداد فيه الأسطر.';

  @override
  String get foldersIgnored =>
      'هذا السيرفر يحفظ كل ملف أعلى التنزيلات أياً كان المجلد المختار، لأن في YTDL_OPTIONS عنده outtmpl. دليل الإعداد يشرح نقله إلى OUTPUT_TEMPLATE.';

  @override
  String get follow => 'متابعة';

  @override
  String get followChannel => 'تابِع قناة';

  @override
  String get followingChannel => 'تتابعها';

  @override
  String get format => 'الصيغة';

  @override
  String framesPerSecond(int count) {
    return '$count إطار/ث';
  }

  @override
  String get hearAction => 'ترجم';

  @override
  String get hearAiOffSaidOnly =>
      'الذكاء الاصطناعي متوقف كله، فيكتب جوالك ما قيل ولا يُرسل شيء للترجمة.';

  @override
  String get hearBody =>
      'لا نص لهذا المقطع. يسمعه Gemini ويكتب ما قيل ثم يترجمه، فتظهر الترجمة على الفيديو.';

  @override
  String get hearBusyBody =>
      'الطلب على Gemini كثير في هذه اللحظة، وجُرّبت نماذجه الأخرى أيضاً. أعد المحاولة بعد دقائق.';

  @override
  String get hearBusyTitle => 'Gemini مشغول الآن';

  @override
  String get hearByGeminiHint => 'كل اللغات · يُرسل صوت المقطع إلى Google';

  @override
  String get hearByPhone => 'هذا الجوال';

  @override
  String get hearByPhoneHint => 'الإنجليزية وحدها · لا يغادر الصوت الجوال';

  @override
  String get hearChangeKey => 'غيّر المفتاح';

  @override
  String get hearCost => 'مجاني ضمن حدّ مفتاحك اليومي';

  @override
  String get hearDailyBody =>
      'يعمل الزر من جديد غداً تلقائياً، أو أضف مفتاحاً مدفوعاً من Google للمزيد.';

  @override
  String get hearDailyTitle => 'بلغ المفتاح المجاني حدّ اليوم';

  @override
  String get hearDelete => 'احذف النص والترجمة';

  @override
  String get hearDeleteBody =>
      'يُحذف النص وترجمته من هذا الجوال ومن مجلد المزامنة، ويعود زر «ترجم».';

  @override
  String get hearDeleteTitle => 'أتحذف ما كتبه Gemini لهذا المقطع؟';

  @override
  String get hearDone => 'تُرجم المقطع · الترجمة على الشاشة';

  @override
  String get hearDoneSaid => 'كُتب ما قيل · النص على الشاشة';

  @override
  String get hearFormat =>
      'لا يقرأ Gemini هذا النوع من الملفات. فرّغه من Ember على الكمبيوتر.';

  @override
  String get hearFreeKeyNote =>
      'بالمفتاح المجاني تستعمل Google ما يصلها لتحسين نماذجها.';

  @override
  String get hearGo => 'اسمعه وترجمه';

  @override
  String get hearGroup => 'مقاطع بلا نص';

  @override
  String get hearHide => 'إخفاء';

  @override
  String get hearInto => 'إلى';

  @override
  String get hearKeyNeeded =>
      'يحتاج هذا إلى مفتاح Gemini، وتمنحه Google مجاناً.';

  @override
  String get hearKeyNote =>
      'يُحفظ في خزنة الجوال المشفّرة · مستقل عن مزوّد الملخص';

  @override
  String get hearKeyOpen => 'افتح Google AI Studio';

  @override
  String get hearKeyRejected =>
      'رفضت Google المفتاح، وقد يكون حُذف. أضف مفتاحاً جديداً.';

  @override
  String get hearKeySave => 'احفظ المفتاح وتابع';

  @override
  String get hearKeyStep1 => 'افتح Google AI Studio وسجّل الدخول بحساب Google.';

  @override
  String get hearKeyStep2 => 'اضغط «Create API key» وانسخه.';

  @override
  String get hearKeyStep3 => 'الصقه هنا.';

  @override
  String get hearMenu => 'ترجم هذا المقطع';

  @override
  String get hearNeedsTranscripts =>
      'يعمل حين يكون «البحث داخل المقاطع» مفعَّلاً.';

  @override
  String get hearPhone => 'السماع على الجوال';

  @override
  String get hearPhoneAudio => 'تعذّر على الجوال قراءة صوت هذا المقطع.';

  @override
  String get hearPhoneBody =>
      'لا نص لهذا المقطع. يسمعه جوالك ويكتب ما قيل، ثم يُترجم فتظهر الترجمة على الفيديو.';

  @override
  String get hearPhoneBusy =>
      'الجوال يسمع مقطعاً آخر الآن. أعد المحاولة حين ينتهي.';

  @override
  String get hearPhoneCost => 'السماع مجاني وعلى جوالك';

  @override
  String get hearPhoneEngine => 'لا يعمل السماع على هذا الجوال.';

  @override
  String get hearPhoneFetchFailed => 'لم يكتمل التنزيل. أعد المحاولة.';

  @override
  String hearPhoneFetching(String percent) {
    return 'يُنزَّل النموذج… $percent';
  }

  @override
  String hearPhoneHint(String size) {
    return 'للمقاطع الإنجليزية، ولا يغادر صوتها الجوال · يُنزَّل $size عند تفعيله';
  }

  @override
  String get hearPhoneModelGone =>
      'نموذج السماع ليس على الجوال. شغّل «السماع على الجوال» من جديد في إعدادات الذكاء.';

  @override
  String get hearPhoneNoTranslator => 'ولا مزوّد للترجمة، فيُكتب ما قيل وحده.';

  @override
  String hearPhoneOffBody(String size) {
    return 'يُحذف النموذج من الجوال ($size)، ويُنزَّل من جديد إن شغّلته ثانيةً.';
  }

  @override
  String get hearPhoneOffTitle => 'أتحذف نموذج السماع؟';

  @override
  String hearPhonePulled(String download) {
    return 'يُنزَّل المقطع من السيرفر$download أولاً.';
  }

  @override
  String hearPhoneReady(String size) {
    return 'جاهز · $size على الجوال';
  }

  @override
  String get hearPhoneSends =>
      'يسمعه جوالك نفسه، ولا يغادره الصوت. ويفهم الإنجليزية وحدها.';

  @override
  String hearPhoneTime(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'نحو $minutes دقيقة على هذا الجوال.',
      many: 'نحو $minutes دقيقة على هذا الجوال.',
      few: 'نحو $minutes دقائق على هذا الجوال.',
      two: 'نحو دقيقتين على هذا الجوال.',
      one: 'نحو دقيقة على هذا الجوال.',
    );
    return '$_temp0';
  }

  @override
  String hearPhoneTranslates(String provider) {
    return 'وتُرسل الأسطر المكتوبة إلى $provider لترجمتها.';
  }

  @override
  String get hearPrivacy =>
      'مع Gemini يُرسل صوت المقطع إلى Google، وبالمفتاح المجاني تستعمل Google ما يصلها لتحسين نماذجها. ولا يُرسل شيء مع «محلي فقط»، ولا من مجلد خاص.';

  @override
  String get hearPrivacyPhone =>
      'ومع السماع على الجوال يبقى الصوت فيه، ولا تُرسل إلا الأسطر المكتوبة إلى مزوّد الترجمة.';

  @override
  String get hearPrivateSaidOnly =>
      'هذا المقطع في مجلد خاص أو عليه وسم خاص، فيكتب جوالك ما قيل ولا تُرسل الأسطر إلى مزوّد الترجمة.';

  @override
  String hearSaidOnly(String why) {
    return 'كُتب ما قيل، ولم يُترجم: $why';
  }

  @override
  String get hearSaidOnlyGo => 'اسمعه دون ترجمة';

  @override
  String hearSends(String size) {
    return 'يُرسل صوت المقطع وحده$size إلى Google Gemini.';
  }

  @override
  String hearSendsPulled(String download, String size) {
    return 'يُنزَّل المقطع من السيرفر$download، ثم يُرسل صوته وحده$size إلى Google Gemini.';
  }

  @override
  String get hearSilentBody =>
      'موسيقى أو صمت، فلا شيء يُترجم. وإن كانت على شاشته كتابة، يصنع Ember ملخصه منها.';

  @override
  String get hearSilentTitle => 'لم يُسمع كلام في هذا المقطع';

  @override
  String hearSourceSaid(String model, String day) {
    return 'سمعه $model · $day';
  }

  @override
  String hearSourceTranslated(String model, String day) {
    return 'سمعه وترجمه $model · $day';
  }

  @override
  String get hearSwitch => 'اسمع وترجم';

  @override
  String get hearSwitchHint => 'زر «ترجم» على كل مقطع لا نص له';

  @override
  String hearTooLargeBody(int limit) {
    return 'الحد نحو $limit دقيقة. فرّغه من Ember على الكمبيوتر، ثم يصل نصه إلى هنا بالمزامنة.';
  }

  @override
  String get hearTooLargeTitle => 'المقطع أطول مما يحتمله الجوال';

  @override
  String get hearUnreachableBody =>
      'لا اتصال بالإنترنت. لم يُحسب شيء من حدّ اليوم.';

  @override
  String get hearUnreachableTitle => 'تعذّر الوصول إلى Gemini';

  @override
  String get hearWho => 'من يسمع';

  @override
  String get hearWhoNone => 'أضف مفتاح Gemini';

  @override
  String get hearWhoReady => 'Gemini · جاهز';

  @override
  String get hearWhoShared => 'Gemini · مفتاح المزوّد';

  @override
  String get helpAboutField => 'عن هذا الحقل';

  @override
  String get inPlaylists => 'في قوائم التشغيل';

  @override
  String get invalidUrl => 'أدخل رابطاً صالحاً';

  @override
  String get itemOptions => 'خيارات العنصر';

  @override
  String get itemUnavailable => 'لم يعد متوفراً';

  @override
  String get jumpToNewest => 'إلى الأحدث';

  @override
  String knownVideos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع مرصود',
      many: '$count مقطعاً مرصوداً',
      few: '$count مقاطع مرصودة',
      two: 'مقطعان مرصودان',
      one: 'مقطع مرصود',
      zero: 'لم يُرصد أي مقطع بعد',
    );
    return '$_temp0';
  }

  @override
  String get language => 'اللغة';

  @override
  String get languageSystem => 'النظام';

  @override
  String get languageSystemHint => 'يتبع لغة هاتفك';

  @override
  String lastBackup(String when) {
    return 'آخر نسخة $when';
  }

  @override
  String lastCheckedAt(String when) {
    return 'آخر تحقق $when';
  }

  @override
  String get latestAdditions => 'أحدث الإضافات';

  @override
  String get licensedUnder => 'مرخَّص برخصة GPL-3.0';

  @override
  String get licenses => 'تراخيص البرمجيات مفتوحة المصدر';

  @override
  String get listSeparator => '، ';

  @override
  String get listenInBackground => 'الاستماع في الخلفية';

  @override
  String get localCopyRemoved => 'أُزيلت النسخة المحلية';

  @override
  String get localNetworkDesc =>
      'يتصل التطبيق بالسيرفر عبر هذا العنوان متى أمكن الوصول إليه.';

  @override
  String get localNetworkSection => 'شبكة محلية';

  @override
  String get localUrlLabel => 'عنوان السيرفر المحلي';

  @override
  String get lockTouch => 'قفل اللمس';

  @override
  String get logsEmpty => 'السجل فارغ';

  @override
  String get logsSanitizedNote =>
      'تُحذف الروابط والعناوين وبيانات الدخول قبل المشاركة';

  @override
  String get madeOffline => 'صار متاحاً دون اتصال';

  @override
  String get makeOffline => 'إتاحة دون اتصال';

  @override
  String get manageTags => 'إدارة الوسوم';

  @override
  String get mediaAccessBlockedMessage =>
      'لن يعرض أندرويد طلب الإذن مجدداً، ففعّل «الصور ومقاطع الفيديو» لهذا التطبيق من إعدادات النظام ثم عُد إليه.';

  @override
  String get mediaAccessGrant => 'السماح';

  @override
  String get mediaAccessMessage =>
      'تنزيلاتك محفوظة في مجلد Download في هاتفك، وأندرويد يطلب إذنك قبل أن يعرضها التطبيق.';

  @override
  String get mediaAccessOpenSettings => 'فتح الإعدادات';

  @override
  String get mediaAccessTitle => 'اسمح بالوصول إلى الوسائط';

  @override
  String mediaDeleteRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لم يُحذف $count ملف: يطلب أندرويد إذنك لحذفها في نافذته، ولم يُعطَ.',
      many:
          'لم يُحذف $count ملفاً: يطلب أندرويد إذنك لحذفها في نافذته، ولم يُعطَ.',
      few:
          'لم تُحذف $count ملفات: يطلب أندرويد إذنك لحذفها في نافذته، ولم يُعطَ.',
      two: 'لم يُحذف ملفان: يطلب أندرويد إذنك لحذفهما في نافذته، ولم يُعطَ.',
      one: 'لم يُحذف: يطلب أندرويد إذنك لحذف هذا الملف في نافذته، ولم يُعطَ.',
    );
    return '$_temp0';
  }

  @override
  String get metubeCredit => 'السيرفر ذاتي الاستضافة الذي يتصل به التطبيق';

  @override
  String get mobileDiscover => 'اكتشف MeTube Super';

  @override
  String get mobileDiscoverAiKey =>
      'ما سبق يعمل بمفتاح من مزوّد تختاره. إعداده دقيقتان.';

  @override
  String get mobileDiscoverBatchLine =>
      'الصق رابط قائمة تشغيل واختر منها ما تريد.';

  @override
  String get mobileDiscoverHearLine =>
      'زر «ترجم» على مقطع بلا نص يكتب ما قيل فيه ويترجمه: على الجوال نفسه للإنجليزية، أو بمفتاح Gemini لكل اللغات.';

  @override
  String get mobileDiscoverHint => 'كل ما يستطيعه التطبيق، سطراً لكل ميزة.';

  @override
  String get mobileDiscoverNetworksLine =>
      'عنوان في البيت وآخر خارجه، والتطبيق يبدّل بينهما وحده.';

  @override
  String get mobileDiscoverOfflineLine =>
      'احفظ نسخة من أي مقطع على الجوال لتشغّله بلا شبكة.';

  @override
  String get mobileDiscoverPipLine =>
      'يبقى الفيديو في نافذة صغيرة حين تخرج من التطبيق.';

  @override
  String get mobileDiscoverQuickLine =>
      'يبدأ التحميل فور المشاركة بجودتك المختارة، بلا ورقة خيارات.';

  @override
  String get mobileDiscoverReading => 'قراءة النص';

  @override
  String get mobileDiscoverReadingLine =>
      'نص المقطع مقالاً: المس جملة ليبدأ التشغيل منها.';

  @override
  String get mobileDiscoverReels => 'القِصار';

  @override
  String get mobileDiscoverReelsLine =>
      'المقاطع القصيرة بملء الشاشة، تُقلَّب بالسحب لأعلى.';

  @override
  String get mobileDiscoverSearchLine =>
      'يبحث فيما قيل في المقاطع، لا في عناوينها وحدها.';

  @override
  String get mobileDiscoverShare => 'شارك مع MeTube';

  @override
  String get mobileDiscoverShareLine =>
      'من يوتيوب أو أي تطبيق: زر المشاركة ثم MeTube Super، ويبدأ التحميل.';

  @override
  String get mobileDiscoverSubscriptionsLine =>
      'تابع قناة أو قائمة، فتصلك مقاطعها الجديدة وحدها مع إشعار.';

  @override
  String get mobileDiscoverSubtitlesLine =>
      'ترجمة المنصة فوق الفيديو، بلغتك إن توفرت.';

  @override
  String get mobileDiscoverSyncLine =>
      'الوسوم والقوائم ونقاط المتابعة مشتركة مع MeTube Ember عبر مجلد تختاره.';

  @override
  String get mobileDiscoverTagsLine =>
      'صنّف مقاطعك بوسومك، وافتح المكتبة مصفّاة بأي وسم.';

  @override
  String get modeAutoNext => 'تلقائي';

  @override
  String get modeRepeatAll => 'تكرار الكل';

  @override
  String get modeRepeatOne => 'تكرار الحالي';

  @override
  String get modeStopAtEnd => 'التوقف في النهاية';

  @override
  String moreChips(int count) {
    return 'المزيد · $count';
  }

  @override
  String get navLibrary => 'المكتبة';

  @override
  String get navMyDownloads => 'تحميلاتي';

  @override
  String get navPlaylists => 'القوائم';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get needsAttention => 'تحتاج انتباهك';

  @override
  String get networkSettings => 'الشبكات';

  @override
  String get networkSettingsSubtitle =>
      'التبديل التلقائي بين عناوين السيرفر المحلية والخارجية';

  @override
  String get neverChecked => 'لم يُتحقَّق بعد';

  @override
  String get newFolder => 'مجلد جديد…';

  @override
  String get newFolderHint => 'مثال: Ai/دروس';

  @override
  String newFromSubscriptions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع جديد من قنواتك',
      many: '$count مقطعاً جديداً من قنواتك',
      few: '$count مقاطع جديدة من قنواتك',
      two: 'مقطعان جديدان من قنواتك',
      one: 'مقطع جديد من قناة تتابعها',
      zero: 'لا جديد',
    );
    return '$_temp0';
  }

  @override
  String get newPlaylistAction => 'قائمة جديدة';

  @override
  String get newTagHint => 'وسم جديد';

  @override
  String get next => 'التالي';

  @override
  String get noBackupsYet => 'لا توجد نسخ بعد';

  @override
  String get noDownloads => 'لا توجد تحميلات';

  @override
  String get noDownloadsMessage =>
      'ستظهر هنا الفيديوهات التي تحمّلها.\nشارك رابط فيديو أو اضغط زر «إضافة رابط».';

  @override
  String get noExternalPlayer => 'لا يوجد مشغل خارجي على الجهاز';

  @override
  String get noFolder => 'بلا مجلد';

  @override
  String get noFolderHint => 'أعلى التنزيلات';

  @override
  String get noLogsFound => 'لا توجد سجلّات';

  @override
  String get noPlayableSource => 'لا مصدر لتشغيل هذا العنصر';

  @override
  String get noPlaylistsMessage => 'أنشئ قائمة لتنظيم فيديوهاتك';

  @override
  String get noResults => 'لا نتائج';

  @override
  String get noResultsMessage => 'لا توجد عناصر مطابقة لبحثك.';

  @override
  String get noServerMessage =>
      'أدخل رابط سيرفر MeTube من الإعدادات لبدء التحميل';

  @override
  String get noServerTitle => 'لا سيرفر بعد';

  @override
  String get noTagsYet => 'لا وسوم بعد، أنشئ أول وسم من الأسفل.';

  @override
  String get noVideosFound => 'مكتبتك فارغة';

  @override
  String get noWarranty => 'يُقدَّم كما هو، بلا أي ضمان.';

  @override
  String get notAffiliated =>
      'تطبيق غير رسمي، لا صلة له بمشروع MeTube ولا yt-dlp، ولا يحظى بتأييدهما.';

  @override
  String notEnoughSpace(String needed, String free) {
    return 'لا تتسع ذاكرة الجوال: يحتاج $needed والمتاح $free';
  }

  @override
  String get nothingHereYet => 'لا يوجد شيء بعد';

  @override
  String get notifyArrivals => 'نبّهني بما يصل تلقائياً';

  @override
  String get notifyArrivalsDesc =>
      'يصلك إشعار واحد حين تصل إلى السيرفر مقاطع جديدة من قناة تتابعها، ويظهر عند فتح التطبيق أو العودة إليه أو تحديث المكتبة، لا أثناء عمله في الخلفية.';

  @override
  String get nowPlaying => 'قيد التشغيل';

  @override
  String get nowPlayingCollapse => 'طيّ لوحة التشغيل';

  @override
  String get nowPlayingExpand => 'إظهار لوحة التشغيل';

  @override
  String get offlineSmartList => 'دون اتصال';

  @override
  String get ok => 'حسناً';

  @override
  String get onServerPhase => 'على السيرفر';

  @override
  String onServerProgress(Object percent) {
    return 'على السيرفر · $percent٪';
  }

  @override
  String get onlyNewVideos =>
      'لا يُنزَّل إلا ما يُنشر من الآن فصاعداً، أما ما نُشر في القناة من قبل فلا يُنزَّل.';

  @override
  String get openChannel => 'فتح القناة';

  @override
  String get openInExternalPlayer => 'فتح في مشغل خارجي';

  @override
  String get openOriginalLink => 'فتح الرابط الأصلي';

  @override
  String get ownFolder => 'احفظ في مجلد خاص بها';

  @override
  String get ownFolderNote =>
      'مجلد داخل تنزيلات السيرفر، تراه في مشاركة الشبكة وفي أي برنامج آخر. يذهب إليه ما ينزل من الآن فقط، وما نزل قبله يبقى مكانه.';

  @override
  String get password => 'كلمة المرور';

  @override
  String get pasteUrlHint => 'الصق الرابط هنا…';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get pauseSubscription => 'إيقاف مؤقت';

  @override
  String percentValue(Object percent) {
    return '$percent٪';
  }

  @override
  String get phoneCopiesSection => 'إلى الجوال';

  @override
  String get pickAnotherFile => 'من ملف آخر…';

  @override
  String get pickAnotherFileSubtitle => 'نسخة من هاتف آخر أو من إصدار سابق';

  @override
  String get pictureInPicture => 'صورة داخل صورة';

  @override
  String get pictureInPictureHelp =>
      'حين تخرج من التطبيق والفيديو يعمل، يبقى في زاوية الشاشة';

  @override
  String get pinPlaylist => 'تثبيت في الصدارة';

  @override
  String get platform => 'المنصّة';

  @override
  String platformCount(Object name, int count) {
    return '$name · $count';
  }

  @override
  String get platformOther => 'أخرى';

  @override
  String get play => 'تشغيل';

  @override
  String get playAll => 'تشغيل الكل';

  @override
  String get playModeLabel => 'الوضع';

  @override
  String get playbackSpeed => 'سرعة التشغيل';

  @override
  String get playerError => 'تعذّر تشغيل هذا الملف';

  @override
  String get playingFromDevice => 'يُشغَّل من جهازك';

  @override
  String get playlist => 'قائمة التشغيل';

  @override
  String get playlistAddClips => 'أضف مقاطع';

  @override
  String playlistAddClipsTo(String name) {
    return 'أضف إلى $name';
  }

  @override
  String playlistAddCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أضف $count مقطعاً',
      few: 'أضف $count مقاطع',
      two: 'أضف مقطعين',
      one: 'أضف مقطعاً واحداً',
      zero: 'أضف مقاطع',
    );
    return '$_temp0';
  }

  @override
  String get playlistAddEmptyLibrary =>
      'ستظهر هنا المقاطع التي تنزّلها لتختار منها.';

  @override
  String get playlistCreated => 'أُنشئت القائمة';

  @override
  String get playlistDeleted => 'حُذفت القائمة';

  @override
  String get playlistDetails => 'تفاصيل القائمة';

  @override
  String get playlistEditHint =>
      'اضغط مطوّلاً لتغيير الترتيب، واسحب الصف جانباً لإزالته.';

  @override
  String get playlistName => 'اسم القائمة';

  @override
  String get playlistNameHint => 'قائمتي';

  @override
  String playlistOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String get playlists => 'قوائم التشغيل';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get previous => 'السابق';

  @override
  String processingHearFailed(String reason) {
    return 'لم يتمّ السماع · $reason';
  }

  @override
  String get processingHeard => 'سُمع';

  @override
  String get processingHearing => 'يسمع المقطع على الجوال';

  @override
  String get processingOpen => 'افتح';

  @override
  String get processingSection => 'قيد المعالجة';

  @override
  String get processingSummarised => 'لُخّص';

  @override
  String get processingSummarising => 'يُلخَّص';

  @override
  String processingSummarisingPart(int step, int steps) {
    return 'يُلخَّص · الجزء $step من $steps';
  }

  @override
  String processingSummaryFailed(String reason) {
    return 'لم يتمّ التلخيص · $reason';
  }

  @override
  String get processingTagged => 'اقتُرحت وسومه';

  @override
  String get processingTagging => 'تُقترح وسومه';

  @override
  String processingTagsFailed(String reason) {
    return 'لم تُقترح الوسوم · $reason';
  }

  @override
  String processingTranslateFailed(String reason) {
    return 'لم تتمّ الترجمة · $reason';
  }

  @override
  String get processingTranslated => 'تُرجم';

  @override
  String processingTranslating(String language, int done, int total) {
    return 'يُترجَم إلى $language · $done من $total';
  }

  @override
  String processingTranslatingStart(String language) {
    return 'يُترجَم إلى $language';
  }

  @override
  String get processingWaiting => 'ينتظر دوره';

  @override
  String get pullingToDevice => 'جارٍ الحفظ في الجهاز…';

  @override
  String pullingToDeviceProgress(Object percent) {
    return 'جارٍ الحفظ في الجهاز · $percent٪';
  }

  @override
  String get quality => 'الجودة';

  @override
  String get quality1080 => 'حتى 1080p';

  @override
  String get quality360 => 'حتى 360p';

  @override
  String get quality480 => 'حتى 480p';

  @override
  String get quality720 => 'حتى 720p';

  @override
  String get qualityAudio => 'الصوت';

  @override
  String get qualityBest => 'الأفضل';

  @override
  String get qualityHelper =>
      'تُعتمد هذه الجودة في التحميل السريع، وفي تحميل القائمة كاملة، وفي «تحميل» من شريط الحافظة، وتكون محددة مسبقاً في نافذة إضافة الرابط؛ لذا يسري أثرها سواء أكان التحميل السريع مفعّلاً أم لا.';

  @override
  String get qualityReading => 'جارٍ قراءة الملف…';

  @override
  String get qualityUnavailable => 'غير متاحة';

  @override
  String get qualityVideo => 'الفيديو';

  @override
  String queueItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصراً',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
      zero: 'لا عناصر',
    );
    return '$_temp0';
  }

  @override
  String get queueLabel => 'قائمة الانتظار';

  @override
  String queuePosition(int position) {
    return 'رقم $position في الطابور';
  }

  @override
  String get queued => 'في الانتظار';

  @override
  String get queuedSection => 'بالانتظار';

  @override
  String get quickDownload => 'التحميل السريع';

  @override
  String get quickDownloadHelp =>
      'حين تشارك رابطاً أو تلصقه يبدأ تحميله فوراً بالجودة الافتراضية دون أي نافذة. والجودة الرقمية سقفٌ في كل مواقع الفيديو، أما SoundCloud فيُحمَّل صوته دائماً.';

  @override
  String get quoteExtendHint => 'المس سطراً آخر لتوسيع الاقتباس';

  @override
  String get quoteMomentLink => 'انسخ رابط هذه اللحظة';

  @override
  String get quotePlayFrom => 'شغّل من هنا';

  @override
  String get quoteTitle => 'اقتباس';

  @override
  String get readingAsMarkdownHint => 'عند كل فقرة وقتها برابط إلى لحظتها';

  @override
  String get readingAsPdfHint => 'للطباعة أو الحفظ';

  @override
  String get readingAsSrtHint => 'سطراً سطراً بأوقاته، لأي مشغّل';

  @override
  String get readingAsText => 'نص للقراءة';

  @override
  String get readingAsTextHint => 'فقرات بلا أوقات، يُلصق في أي تطبيق';

  @override
  String get readingHint => 'انقر جملة لتسمعها من هناك';

  @override
  String readingMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نحو $count دقيقة قراءة',
      many: 'نحو $count دقيقة قراءة',
      few: 'نحو $count دقائق قراءة',
      two: 'نحو دقيقتين قراءة',
      one: 'نحو دقيقة قراءة',
    );
    return '$_temp0';
  }

  @override
  String get readingRead => 'اقرأ';

  @override
  String get readingShare => 'شارك النص';

  @override
  String get readingTextSize => 'مقاس الخط';

  @override
  String get reelsEndBack => 'عودة للمكتبة';

  @override
  String get reelsEndContinue => 'متابعة بقية القائمة';

  @override
  String get reelsEndReplay => 'إعادة من البداية';

  @override
  String get reelsEndTitle => 'وصلت إلى آخر القِصار';

  @override
  String get reelsSwipeHint => 'اسحب لأعلى للمقطع التالي';

  @override
  String get refresh => 'تحديث';

  @override
  String get remove => 'إزالة';

  @override
  String removedFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُزيل $count تحميل فاشل',
      many: 'أُزيل $count تحميلاً فاشلاً',
      few: 'أُزيلت $count تحميلات فاشلة',
      two: 'أُزيل تحميلان فاشلان',
      one: 'أُزيل تحميل فاشل واحد',
      zero: 'لا شيء لإزالته: لم تعد فاشلة',
    );
    return '$_temp0';
  }

  @override
  String get removeFailed => 'أزل الفاشلة';

  @override
  String get removeFailedBody =>
      'يُزال من قائمة السيرفر ما فشل فقط. وكل ما اكتمل، وهو ما تعرضه مكتبتك، يبقى كما هو تماماً.';

  @override
  String removeFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إزالة $count تحميل فاشل؟',
      many: 'إزالة $count تحميلاً فاشلاً؟',
      few: 'إزالة $count تحميلات فاشلة؟',
      two: 'إزالة تحميلين فاشلين؟',
      one: 'إزالة تحميل فاشل واحد؟',
    );
    return '$_temp0';
  }

  @override
  String get removeFromFavorites => 'إزالة من المفضلة';

  @override
  String get removeLocalCopy => 'إزالة النسخة المحلية';

  @override
  String removeUnavailable(int count) {
    return 'إزالة غير المتوفر ($count)';
  }

  @override
  String get removedFromFavorites => 'أُزيل من المفضلة';

  @override
  String get removedFromPlaylist => 'أُزيل من القائمة';

  @override
  String get rename => 'إعادة تسمية';

  @override
  String get renameTag => 'إعادة تسمية الوسم';

  @override
  String get reportBug => 'الإبلاغ عن مشكلة';

  @override
  String get restoreConfirm =>
      'هل تريد استعادة البيانات من النسخة الاحتياطية؟ ستحلّ محل قوائمك ووسومك وإعداداتك الحالية.';

  @override
  String get restoreData => 'استعادة';

  @override
  String get restoreFailed => 'فشلت الاستعادة: ملف النسخة الاحتياطية غير صالح';

  @override
  String get restorePickBody =>
      'في هذا الجوال تنزيلات MeTube Lite بلا إعدادات، كما يحدث بعد إعادة التثبيت. إن كانت لديك نسخة احتياطية فاخترها؛ يكتبها التطبيق في Download/MeTube_Lite/backups.';

  @override
  String get restorePickChoose => 'اختر نسخة';

  @override
  String get restorePickTitle => 'استعادة إعداداتك؟';

  @override
  String restoreServerLine(String server) {
    return 'السيرفر في هذه النسخة: $server';
  }

  @override
  String get restoreSettings => 'استعادة جميع البيانات';

  @override
  String get restoreSuccess => 'استُعيدت البيانات بنجاح';

  @override
  String resultsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نتيجة',
      few: '$count نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
      zero: 'لا نتائج',
    );
    return '$_temp0';
  }

  @override
  String get resumeSubscription => 'استئناف';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get retryAll => 'أعد محاولة الكل';

  @override
  String get saveSettings => 'حفظ الإعدادات';

  @override
  String get saveToDevice => 'حفظ في الجهاز';

  @override
  String get savedOnDevice => 'محفوظ في الجهاز';

  @override
  String get screenAll => 'كل ما كُتب';

  @override
  String get screenCommands => 'أوامر';

  @override
  String get screenCopyPrompt => 'انسخ البرومبت';

  @override
  String get screenFailedMissing =>
      'لا تتوفر على هذا الجوال خدمات Google Play التي يعتمد عليها القارئ.';

  @override
  String get screenFailedNoSource =>
      'المقطع ليس على هذا الجوال، والسيرفر لا يستجيب.';

  @override
  String get screenFailedReader => 'لم يعمل قارئ النصوص على الجوال.';

  @override
  String get screenFound => 'ما على الشاشة';

  @override
  String get screenLinks => 'روابط';

  @override
  String get screenNoneLatin =>
      'لم يُقرأ نص بالحروف اللاتينية في لقطات هذا المقطع.';

  @override
  String get screenNotSaid => 'هذا ما كُتب في المقطع، لا ما قيل فيه.';

  @override
  String get screenPhoneHint =>
      'يقرأ الروابط والأوامر والبرومبتات المكتوبة بالحروف اللاتينية. القراءة على الجوال نفسه، ولا تغادره أي صورة. لا يقرأ العربية.';

  @override
  String get screenPhoneNote =>
      'ما يُقرأ يظهر في لسان «الشاشة» للمقطع، وفي قائمته.';

  @override
  String get screenPhoneSwitch => 'اقرأ نص الشاشة على هذا الجوال';

  @override
  String get screenPreparing => 'يُجهَّز القارئ…';

  @override
  String get screenPrivateBody =>
      'لا تُرسل صور هذا المقطع إلى أي مزوّد. يمكنك قراءته على الجوال.';

  @override
  String get screenPrivateTitle => 'مقطع من مجلد خاص';

  @override
  String get screenPrompts => 'برومبتات';

  @override
  String get screenReadAgain => 'اقرأ الشاشة من جديد';

  @override
  String get screenRepos => 'مستودعات';

  @override
  String screenSendBody(int count, String tokens) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ستُرسل $count صورة من هذا المقطع إلى Gemini ليقرأ ما كُتب فيها، بنحو $tokens توكن. ويُطلب من Gemini ألا يحفظ شيئاً بعد الرد.',
      many:
          'ستُرسل $count صورة من هذا المقطع إلى Gemini ليقرأ ما كُتب فيها، بنحو $tokens توكن. ويُطلب من Gemini ألا يحفظ شيئاً بعد الرد.',
      few:
          'ستُرسل $count صور من هذا المقطع إلى Gemini ليقرأ ما كُتب فيها، بنحو $tokens توكن. ويُطلب من Gemini ألا يحفظ شيئاً بعد الرد.',
      two:
          'ستُرسل صورتان من هذا المقطع إلى Gemini ليقرأ ما كُتب فيها، بنحو $tokens توكن. ويُطلب من Gemini ألا يحفظ شيئاً بعد الرد.',
      one:
          'ستُرسل صورة واحدة من هذا المقطع إلى Gemini ليقرأ ما كُتب فيها، بنحو $tokens توكن. ويُطلب من Gemini ألا يحفظ شيئاً بعد الرد.',
    );
    return '$_temp0';
  }

  @override
  String get screenSendGo => 'أرسل';

  @override
  String get screenSendHint =>
      'يقرأ العربية أيضاً ويفهم ما في الصورة، لكن صور المقطع تُرسل إلى Gemini. تُسأل قبل كل مقطع، ولا يُرسل مقطع من مجلد خاص.';

  @override
  String screenSendMore(String count) {
    return '+ $count';
  }

  @override
  String get screenSendNoKey =>
      'يحتاج إلى مفتاح Gemini، وهو مفتاح «اسمع وترجم» نفسه في صفحة المزوّد.';

  @override
  String get screenSendSwitch => 'أرسل لقطات المقطع إلى المزوّد ليقرأها';

  @override
  String get screenSendTitle => 'أترسل صور المقطع إلى Gemini؟';

  @override
  String get screenSending => 'يقرأ Gemini الشاشة…';

  @override
  String get screenSettingsGroup => 'نص الشاشة';

  @override
  String get screenSkills => 'مهارات';

  @override
  String screenSourceBy(String name, String date) {
    return 'قرأه $name · $date';
  }

  @override
  String screenSourcePhone(String date) {
    return 'قُرئ على هذا الجوال · $date · الحروف اللاتينية وحدها';
  }

  @override
  String get screenTab => 'الشاشة';

  @override
  String get screenWhere => 'أين تُقرأ الشاشة؟';

  @override
  String get screenWhereGemini => 'عند Gemini';

  @override
  String get screenWhereGeminiHint => 'يقرأ العربية أيضاً · تُرسل صور المقطع';

  @override
  String get screenWherePhone => 'على هذا الجوال';

  @override
  String get screenWherePhoneHint =>
      'الحروف اللاتينية وحدها · لا تغادر الجوالَ أي صورة';

  @override
  String get searchLogs => 'بحث في السجلّات…';

  @override
  String get searchVideos => 'بحث في الفيديوهات…';

  @override
  String get seekBackward10 => 'إرجاع ١٠ ثوانٍ';

  @override
  String get seekForward10 => 'تقديم ١٠ ثوانٍ';

  @override
  String get selectAll => 'تحديد الكل';

  @override
  String selected(int count) {
    return 'المحدد: $count';
  }

  @override
  String selectedCount(int count) {
    return 'المحدد: $count';
  }

  @override
  String get serverConfiguration => 'إعداد السيرفر';

  @override
  String serverFailuresLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تحميل لم يكتمل على السيرفر',
      many: '$count تحميلاً لم يكتمل على السيرفر',
      few: '$count تحميلات لم تكتمل على السيرفر',
      two: 'تحميلان لم يكتملا على السيرفر',
      one: 'تحميل واحد لم يكتمل على السيرفر',
    );
    return '$_temp0';
  }

  @override
  String get serverFailuresNote =>
      'أوقفها السيرفر بخطأ، سواء أُضيفت من هذا الجوال أو من اشتراك أو من صفحة MeTube.';

  @override
  String get serverFailuresTitle => 'لم تكتمل على السيرفر';

  @override
  String serverFilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملفاً على السيرفر',
      few: '$count ملفات على السيرفر',
      two: 'ملفان على السيرفر',
      one: 'ملف واحد على السيرفر',
      zero: 'لا ملفات على السيرفر',
    );
    return '$_temp0';
  }

  @override
  String get serverHttpWarning =>
      'العنوان الذي يبدأ بـ ‎http://‎ خارج شبكة البيت يُرسل كلمة المرور دون تشفير. استعمل عنواناً يبدأ بـ ‎https://‎ حين تتصل من خارجه.';

  @override
  String get serverKeepsFilesBody =>
      'يُحذف العنصر من السجل لكن ملفه يبقى على القرص، فتمتلئ مساحة السيرفر. اضبط DELETE_FILE_ON_TRASHCAN=true في حاوية MeTube.';

  @override
  String get serverKeepsFilesTitle => 'خادمك لا يحذف الملفات';

  @override
  String serverQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count في الانتظار',
      few: '$count في الانتظار',
      two: 'اثنان في الانتظار',
      one: 'واحد في الانتظار',
      zero: '',
    );
    return '$_temp0';
  }

  @override
  String get serverSearchHint =>
      'يبحث عن MeTube في شبكة Wi‑Fi التي يتصل بها هذا الجوال، حين تنقر فقط.';

  @override
  String get serverStatusChecking => 'جارٍ فحص الاتصال…';

  @override
  String get serverStatusConnected => 'متصل بالسيرفر';

  @override
  String get serverStatusOffline => 'تعذّر الوصول للخادم';

  @override
  String get serverStatusUnconfigured => 'لم يُضبط السيرفر';

  @override
  String get serverUnreachableLocalHint =>
      'ما زال بإمكانك تشغيل المقاطع المحفوظة على هاتفك.';

  @override
  String get serverUrl => 'رابط السيرفر (MeTube)';

  @override
  String get serverUrlHelpBody =>
      'عنوان خادم MeTube، مثل http://192.168.1.10:8081. في المنزل استخدم عنوان IP المحلي مع HTTP العادي، ومن خارج المنزل استخدم عنوان HTTPS (مثل Cloudflare Tunnel).';

  @override
  String get serverUrlHelpTitle => 'حول رابط السيرفر';

  @override
  String get serverUrlHint => 'http://192.168.1.5:8086 أو https://domain.com';

  @override
  String get serverUrlRequired => 'رابط السيرفر مطلوب';

  @override
  String serverVersionLabel(String version) {
    return 'MeTube $version';
  }

  @override
  String serverVersionOutdated(String latest) {
    return 'يتوفر تحديث: $latest';
  }

  @override
  String get serverVersionUnknown => 'الإصدار غير معروف';

  @override
  String get settings => 'الإعدادات';

  @override
  String get settingsBackup => 'النسخ الاحتياطي';

  @override
  String get settingsDownloads => 'التحميل';

  @override
  String get settingsGroupAi => 'الذكاء الاصطناعي';

  @override
  String get settingsGroupApp => 'التطبيق';

  @override
  String get settingsGroupData => 'البيانات';

  @override
  String get settingsGroupServer => 'السيرفر';

  @override
  String get settingsPlayback => 'التشغيل';

  @override
  String get settingsSaved => 'حُفظت الإعدادات';

  @override
  String settingsSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إعداد',
      many: '$count إعداداً',
      few: '$count إعدادات',
      two: 'إعدادان',
      one: 'إعداد واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsSearchHiddenAfter(String name) {
    return 'يظهر بعد تشغيل «$name»';
  }

  @override
  String get settingsSearchHiddenLocal => 'للمزوّد المحلي على شبكتك وحده';

  @override
  String get settingsSearchHiddenOnline => 'للمزوّد عبر الإنترنت وحده';

  @override
  String get settingsSearchHiddenProvider => 'يظهر بعد إضافة مزوّد';

  @override
  String get settingsSearchHint => 'ابحث في الإعدادات';

  @override
  String get settingsSearchNone => 'لا إعداد بهذه الكلمة';

  @override
  String get settingsSearchSuggest => 'جودة، إشعار، مفتاح، ترجمة';

  @override
  String get settingsSearchTry => 'جرّب كلمة أخرى، مثل:';

  @override
  String settingsSearchVia(String word) {
    return 'يطابق: $word';
  }

  @override
  String get settingsTranscripts => 'النصوص والترجمة';

  @override
  String get settingsValueArrivals => 'إشعار بما يصل';

  @override
  String get settingsValueAuto => 'تلقائي';

  @override
  String settingsValueChannels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قناة',
      many: '$count قناة',
      few: '$count قنوات',
      two: 'قناتان',
      one: 'قناة واحدة',
      zero: 'لا قنوات بعد',
    );
    return '$_temp0';
  }

  @override
  String get settingsValueCloudflare => 'Cloudflare Access';

  @override
  String get settingsValueCompatOff => 'أفضل توافق: معطّل';

  @override
  String get settingsValueCompatOn => 'أفضل توافق: مفعّل';

  @override
  String get settingsValueExternalNow => 'الخارجي الآن';

  @override
  String get settingsValueLocalNow => 'المحلي الآن';

  @override
  String get settingsValueManual => 'يدوي';

  @override
  String get settingsValueNoPassword => 'بلا كلمة مرور';

  @override
  String get settingsValueNotSet => 'لم يُضبط بعد';

  @override
  String get settingsValueOff => 'معطّل';

  @override
  String get settingsValueOn => 'مفعّل';

  @override
  String get settingsValueQuick => 'سريع';

  @override
  String get settingsValueSubtitlesShown => 'الترجمة ظاهرة';

  @override
  String get settingsValueWifiOnly => 'Wi‑Fi فقط';

  @override
  String get settingsWordsAbout => 'المطور، رخصة، مصدر، GitHub، الإصدار';

  @override
  String get settingsWordsAddresses => 'عنوان خارجي، داخلي، بديل، احتياطي';

  @override
  String get settingsWordsArrivals => 'إشعار، تنبيه، اشتراكات، قنوات، جديد';

  @override
  String get settingsWordsAutoSwitch => 'تلقائي، بديل، شبكة خارجية';

  @override
  String get settingsWordsBackup => 'نسخة احتياطية، استرجاع، نقل، جوال جديد';

  @override
  String get settingsWordsBrowser => 'إضافة، كروم، إشارة مرجعية، متصفح';

  @override
  String get settingsWordsCap => 'سقف، ميزانية، تكلفة، حد، دولار، استهلاك';

  @override
  String get settingsWordsChannels => 'قنوات، متابعة، اشتراك';

  @override
  String get settingsWordsClipboard => 'حافظة، نسخ، لصق';

  @override
  String get settingsWordsCloudflare => 'مفتاح الوصول، رمز، توكن، نفق';

  @override
  String get settingsWordsCompat => 'تقطيع، لا يعمل، توافق، AV1، فيديو أسود';

  @override
  String get settingsWordsCookies =>
      'تسجيل الدخول، 403، محظور، مقيّد بالعمر، يوتيوب';

  @override
  String get settingsWordsDaily => 'حد يومي، تلقائي';

  @override
  String get settingsWordsErase => 'حذف، مسح، تنظيف';

  @override
  String get settingsWordsFetchText => 'نص، ترجمة، كابشن';

  @override
  String get settingsWordsFolders => 'مسار، مكان الحفظ، تنزيلات، مجلد';

  @override
  String get settingsWordsFrames => 'لقطات، صور، إطارات، فيديو';

  @override
  String get settingsWordsHear =>
      'سماع، تفريغ، صوت، Gemini، Whisper، مقطع بلا نص';

  @override
  String get settingsWordsHotkey =>
      'اختصار، مفتاح، لوحة المفاتيح، أزرار الوسائط';

  @override
  String get settingsWordsKey => 'مفتاح، API، رمز، توكن';

  @override
  String get settingsWordsLan => 'اكتشاف، شبكة محلية، بحث تلقائي';

  @override
  String get settingsWordsLanguage => 'عربي، إنجليزي، لغة الواجهة';

  @override
  String get settingsWordsLocal => 'محلي، بلا إنترنت، Ollama، LM Studio';

  @override
  String get settingsWordsLogin => 'حساب، دخول، مصادقة، مفتاح السيرفر';

  @override
  String get settingsWordsLogs => 'سجل، أخطاء، مشكلة، تشخيص، بلاغ';

  @override
  String get settingsWordsManageText => 'حذف النصوص، مساحة، تنظيف';

  @override
  String get settingsWordsMcp => 'MCP، Claude، مساعد، ربط، Claude Code';

  @override
  String get settingsWordsNotices => 'إشعار، تنبيه، انتهى';

  @override
  String get settingsWordsOcr => 'OCR، نص الشاشة، قراءة الصورة';

  @override
  String get settingsWordsPip => 'نافذة عائمة، نافذة صغيرة، PiP';

  @override
  String get settingsWordsPrivate => 'خاص، مخفي، حماية، خصوصية';

  @override
  String get settingsWordsProvider =>
      'ذكاء، DeepSeek، Gemini، OpenAI، Claude، نموذج، API';

  @override
  String get settingsWordsQuality => 'دقة، 1080، 720، صوت فقط، MP3، حجم الملف';

  @override
  String get settingsWordsQuestions => 'أسئلة، اسأل، خطوات، توكن، حد';

  @override
  String get settingsWordsQuick => 'بنقرة، فوري، مباشر';

  @override
  String get settingsWordsRetry => 'انقطاع، فشل، إعادة';

  @override
  String get settingsWordsSave => 'حفظ، كتابة، وسم، قائمة';

  @override
  String get settingsWordsSearchInside => 'بحث، نص، فهرسة، ما قيل';

  @override
  String get settingsWordsSent => 'ما أُرسل، سجل، خصوصية';

  @override
  String get settingsWordsServer => 'عنوان، رابط، IP، NAS، اتصال، منفذ';

  @override
  String get settingsWordsShorts => 'ريلز، شورتس، مقاطع قصيرة';

  @override
  String get settingsWordsSpeech => 'تفريغ، Whisper، سماع، نص من الصوت';

  @override
  String get settingsWordsStartup => 'إقلاع، تشغيل تلقائي، بدء';

  @override
  String get settingsWordsStopAi => 'إيقاف، تعطيل، إطفاء الذكاء';

  @override
  String get settingsWordsSubtitles => 'ترجمة، كابشن، خط، حجم';

  @override
  String get settingsWordsSummary => 'ملخص، تلخيص، طول، تعليمات';

  @override
  String get settingsWordsSync =>
      'Syncthing، مزامنة، مجلد، أجهزة، الجوال والكمبيوتر';

  @override
  String get settingsWordsTags => 'وسوم، تصنيف، تلقائي، تاغ';

  @override
  String get settingsWordsTest => 'فحص، اتصال، يعمل';

  @override
  String get settingsWordsTheme => 'ليلي، داكن، فاتح، نهاري، وضع';

  @override
  String get settingsWordsTips => 'شرح، مساعدة، تلميح';

  @override
  String get settingsWordsTranslate => 'ترجمة، لغة، مصطلحات';

  @override
  String get settingsWordsTray => 'إغلاق، خلفية، تصغير، درج';

  @override
  String get settingsWordsUiSize => 'تكبير، تصغير، حجم الخط، زوم';

  @override
  String get settingsWordsUpdates => 'إصدار جديد، تحديث، نسخة';

  @override
  String get settingsWordsWifi => 'بيانات الجوال، باقة، واي فاي';

  @override
  String get setupServer => 'إعداد السيرفر';

  @override
  String get share => 'مشاركة';

  @override
  String get shareGoesOn =>
      'التجهيز مستمر في الخلفية، وتُفتح قائمة المشاركة حين يجهز. تقدّمه في التنزيلات.';

  @override
  String get shareLargeBody =>
      'يُنزَّل إلى هذا الجوال أولاً، ثم تُفتح قائمة المشاركة.';

  @override
  String shareLargeTitle(String size) {
    return 'تنزيل $size للمشاركة؟';
  }

  @override
  String get shareLogs => 'مشاركة السجلات';

  @override
  String get shareMessagingLimit =>
      'واتساب وتيليجرام يقبلان حتى 2 GB؛ وللأكبر استعمل Drive أو Quick Share.';

  @override
  String get shareOpening => 'جارٍ فتح قائمة المشاركة…';

  @override
  String get shareOpeningHint => 'الملف الكبير يحتاج بضع ثوانٍ لتسليمه.';

  @override
  String get sharePreparing => 'تجهيز المشاركة';

  @override
  String shareProgressOf(String received, String total) {
    return '$received من $total';
  }

  @override
  String get shareReady => 'جاهز للمشاركة';

  @override
  String get shareSelected => 'مشاركة المحدد';

  @override
  String get sharedLinksAdd => 'أضفها';

  @override
  String get sharedLinksBody => 'يذهب كل رابط منها إلى السيرفر لتنزيله.';

  @override
  String sharedLinksCapped(int max) {
    return 'أُضيف أول $max رابطاً فقط.';
  }

  @override
  String sharedLinksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إضافة $count رابط؟',
      many: 'إضافة $count رابطاً؟',
      few: 'إضافة $count روابط؟',
      two: 'إضافة رابطين؟',
      one: 'إضافة رابط واحد؟',
    );
    return '$_temp0';
  }

  @override
  String get shortsFilter => 'قِصار';

  @override
  String showChannel(String channel) {
    return 'كل مقاطع $channel';
  }

  @override
  String get shuffle => 'تشغيل عشوائي';

  @override
  String get signInRequired => 'يلزم تسجيل الدخول';

  @override
  String get signInRequiredHint =>
      'رفض السيرفر بيانات الدخول المحفوظة. حدّث اسم المستخدم وكلمة المرور في الإعدادات.';

  @override
  String get size => 'الحجم';

  @override
  String get smartPlaylists => 'قوائم ذكية';

  @override
  String get sortAndFilter => 'الترتيب والتصفية';

  @override
  String get sortAndPlatform => 'الترتيب والمنصة';

  @override
  String get sortBy => 'ترتيب حسب';

  @override
  String get sortLargest => 'الأكبر حجماً';

  @override
  String get sortNameAZ => 'الاسم أ–ي';

  @override
  String get sortNameZA => 'الاسم ي–أ';

  @override
  String get sortNewest => 'الأحدث';

  @override
  String get sortOldest => 'الأقدم';

  @override
  String get sortSmallest => 'الأصغر حجماً';

  @override
  String get sortedByLastPlayed => 'حسب آخر تشغيل';

  @override
  String get source => 'المصدر';

  @override
  String get sourceCode => 'الشيفرة المصدرية';

  @override
  String get starAskBody =>
      'مجاني ومفتوح المصدر، بلا إعلانات ولا حساب. نجمة منك على GitHub تساعد غيرك على العثور عليه.';

  @override
  String get starAskIdeas => 'اقترح فكرة أو أبلغ عن مشكلة';

  @override
  String get starAskLater => 'ربما لاحقاً';

  @override
  String get starAskNever => 'لا تُظهره مجدداً';

  @override
  String get starAskStar => 'ضع نجمة على GitHub';

  @override
  String starAskTitle(String app) {
    return 'هل أعجبك $app؟';
  }

  @override
  String get startDownload => 'ابدأ التحميل';

  @override
  String get statsAiOffBody =>
      'أُوقفت أعمال الذكاء من الإعدادات، وما صُنع قبل الإيقاف محفوظ.';

  @override
  String get statsAiOffTitle => 'الذكاء متوقف';

  @override
  String get statsAiOptionalBody =>
      'لخّص مقاطعك وترجمها وصنّفها بمفتاحك أنت. اختيارية، والتطبيق كامل بدونها.';

  @override
  String get statsAiOptionalTitle => 'ميزات الذكاء الاصطناعي، إن أردتها';

  @override
  String get statsAiTitle => 'الذكاء في مكتبتك';

  @override
  String get statsNotFinished => 'لم تكملها';

  @override
  String statsOfClips(int total, int done) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done من $total مقطع',
      many: '$done من $total مقطعاً',
      few: '$done من $total مقاطع',
      two: '$done من مقطعين',
      one: '$done من مقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String statsOfTotal(int done, int total) {
    return '$done من $total';
  }

  @override
  String statsStoppedAt(String time) {
    return 'توقفت عند $time';
  }

  @override
  String get statsSummarized => 'لها ملخص';

  @override
  String statsTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع مصنّف',
      many: '$count مقطعاً مصنّفاً',
      few: '$count مقاطع مصنّفة',
      two: 'مقطعان مصنّفان',
      one: 'مقطع مصنّف',
      zero: 'لا مقطع مصنّف',
    );
    return '$_temp0';
  }

  @override
  String get statsThisMonth => 'استهلاك هذا الشهر';

  @override
  String get statsTopTags => 'أكثر الوسوم';

  @override
  String statsUntagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع بلا وسم',
      many: '$count مقطعاً بلا وسم',
      few: '$count مقاطع بلا وسم',
      two: 'مقطعان بلا وسم',
      one: 'مقطع بلا وسم',
    );
    return '$_temp0';
  }

  @override
  String get status => 'الحالة';

  @override
  String get streamingFromServer => 'يُبثّ من السيرفر';

  @override
  String subscriptionAdded(String name) {
    return 'تتابع الآن $name';
  }

  @override
  String get subscriptionName => 'الاسم';

  @override
  String get subscriptionPaused => 'موقوفة مؤقتاً';

  @override
  String get subscriptionQuality => 'جودة التنزيل لهذه القناة';

  @override
  String get subscriptionQualityHelp =>
      'يثبّت السيرفر الجودة التي تختارها عند المتابعة ولا يسمح بتغييرها. لتغييرها اضغط «افحص الآن» أولاً، ثم ألغِ المتابعة وتابع القناة من جديد.\n\nقد يعني «الأفضل» دقة 4K بترميز AV1، وهي تعمل بسلاسة على الجوالات الحديثة. فإن رأيت تقطيعاً فجوالك لا يفك ترميز AV1 عتادياً: اختر 1080p، أو فعّل «أفضل توافق للتشغيل» قبل المتابعة.';

  @override
  String get subscriptionQualityNote => 'لا تُغيَّر بعد المتابعة.';

  @override
  String get subscriptions => 'الاشتراكات';

  @override
  String get subscriptionsEmpty => 'لا قنوات متابَعة بعد';

  @override
  String get subscriptionsEmptyBody =>
      'تابِع قناة، وسينزّل السيرفر تلقائياً كل مقطع جديد تنشره ليصل إلى مكتبتك مباشرة. أما ما نُشر قبل المتابعة فلا يُنزَّل.';

  @override
  String get subscriptionsSubtitle => 'قنوات يتابعها السيرفر نيابةً عنك';

  @override
  String get subscriptionsUnsupported => 'نسخة MeTube لديك لا تدعم الاشتراكات';

  @override
  String get subscriptionsUnsupportedBody =>
      'حدّث حاوية MeTube إلى إصدار يدعم اشتراكات القنوات، ثم عد إلى هنا. بقية ميزات التطبيق تعمل كالمعتاد.';

  @override
  String get subtitles => 'الترجمة على الفيديو';

  @override
  String get subtitlesBackground => 'الخلفية';

  @override
  String get subtitlesBackgroundFaint => 'خفيفة';

  @override
  String get subtitlesBackgroundHelp =>
      'اللون الذي يظهر خلف الكلمات. وإن اخترت «بلا خلفية» أحاط بكل حرف حدٌّ داكن ليبقى مقروءاً فوق الصور الفاتحة.';

  @override
  String get subtitlesBackgroundNone => 'بلا خلفية';

  @override
  String get subtitlesBackgroundSolid => 'داكنة';

  @override
  String get subtitlesHide => 'إخفاء الترجمة';

  @override
  String get subtitlesInShorts => 'الترجمة في الشورتس';

  @override
  String get subtitlesInShortsHelp =>
      'معطّلة افتراضياً، لأن كثيراً من الشورتس يُكتب كلامها على الصورة أصلاً.';

  @override
  String get subtitlesLanguage => 'لغة الترجمة';

  @override
  String get subtitlesShow => 'إظهار الترجمة';

  @override
  String get subtitlesShowHelp =>
      'تظهر فوق الفيديو في المقاطع التي لها نص، ويؤدي زر CC في المشغّل العمل نفسه.';

  @override
  String get subtitlesSize => 'حجم الخط';

  @override
  String get subtitlesSizeLarge => 'كبير';

  @override
  String get subtitlesSizeMedium => 'متوسط';

  @override
  String get subtitlesSizeSmall => 'صغير';

  @override
  String get subtitlesStyleTip =>
      'لتغيير الحجم والخلفية أثناء المشاهدة، اضغط مطولاً على زر CC في المشغّل.';

  @override
  String get syncDeviceQuiet =>
      'لم يصل منه شيء منذ أكثر من يومين. إن كان مستعملاً فالأرجح أن برنامج المزامنة متوقف أو نائم، عليه أو هنا، فالجوال يُنيم التطبيقات التي يظنها غير مستعملة.';

  @override
  String get syncPhoneCameBack =>
      'غاب هذا الجوال أكثر من 90 يوماً، فأُخذت بيانات أجهزتك الأخرى أولاً.';

  @override
  String get syncPhoneFailed =>
      'تعذّرت قراءة مجلد المزامنة. اختره من جديد إن نُقل أو سُحب إذنه.';

  @override
  String syncPhoneForgetBody(String device) {
    return 'لن يُقرأ $device بعد الآن، وتُنقل نصوصه إلى مجلد هذا الجوال أولاً فلا يضيع منها شيء. استعمله لجهاز ضاع أو بِيع.';
  }

  @override
  String get syncPhoneGuide =>
      'داخل البيت: Syncthing-Fork (من F-Droid) على هذا الجوال، ومعه Syncthing على الكمبيوتر، يتشاركان مجلداً واحداً، واضبطه على «Wi‑Fi فقط» توفيراً للبطارية. وعبر السحابة: FolderSync مع المجلد السحابي الذي يستعمله الكمبيوتر.';

  @override
  String get syncPhoneHint =>
      'تعكس الوسوم والمفضلة والقوائم ومواضع التوقف والنصوص بين هذا الجوال وبين MeTube Ember على الكمبيوتر، عبر مجلد يزامنه برنامج تختاره. ولا يُرسَل شيء من هنا إلى أي خدمة.';

  @override
  String get syncPhoneNoOthers =>
      'لا جهاز آخر في هذا المجلد بعد. شغّل المزامنة في MeTube Ember بالمجلد نفسه.';

  @override
  String get syncPhoneOff => 'متوقفة، ولا يخرج شيء من هذا الجوال.';

  @override
  String syncPhoneThisDevice(String name) {
    return 'هذا الجوال: $name';
  }

  @override
  String get syncTitle => 'المزامنة مع الكمبيوتر';

  @override
  String get tagActionsHint => 'اضغط مطوّلاً على وسم لإعادة تسميته أو حذفه.';

  @override
  String get tagFilterHint =>
      'اضغط الوسم لإظهار مقاطعه، ومرة ثانية لإخفائها، وثالثة لإلغائه.';

  @override
  String tagLimitReached(int max) {
    return 'الحد الأقصى $max وسماً. احذف وسماً من «إدارة الوسوم» لتضيف غيره.';
  }

  @override
  String get tags => 'الوسوم';

  @override
  String get tagsOpenFiltered => 'تفتح المكتبة مصفّاةً بالوسم';

  @override
  String get testingConnection => 'جارٍ اختبار الاتصال…';

  @override
  String get textSourceAddSpeech => 'أضف تفريغاً آلياً';

  @override
  String get textSourceAddSpeechQueued =>
      'دخل طابور التفريغ. ويظهر هنا بجانب نص المنصة حين يتمّ.';

  @override
  String textSourceButton(String source) {
    return 'مصدر النص: $source';
  }

  @override
  String get textSourceFetch => 'اجلب نص المنصة';

  @override
  String get textSourceFromEmber =>
      'التفريغ الآلي يُضاف من MeTube Ember على الكمبيوتر، ويصل هنا بالمزامنة.';

  @override
  String textSourceModel(String model) {
    return 'النموذج $model';
  }

  @override
  String get textSourcePreferAi => 'فضّل نص الذكاء حين يتوفر';

  @override
  String get textSourcePreferAiHint =>
      'حين يكون للغة نص من المنصة وتفريغ آلي، يُعرض التفريغ أولاً. واختيارك لمقطع يغلب هذا.';

  @override
  String get textSourceRefetch => 'أعد جلبه من المنصة';

  @override
  String textSourceTitle(String language) {
    return 'مصدر النص · $language';
  }

  @override
  String get theme => 'السمة';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeSystem => 'النظام';

  @override
  String get titleFilter => 'نزّل فقط المقاطع التي يحتوي عنوانها على';

  @override
  String get titleFilterHelp =>
      'لا ينزّل السيرفر مقطعاً جديداً من هذه القناة إلا إذا احتوى عنوانه على ما تكتبه هنا.\n\n• كلمة عادية تكفي: الحلقة\n• أيّ كلمة من عدة كلمات: الحلقة|الجزء (العلامة | تعني «أو»)\n• في الإنجليزية يُفرَّق بين الأحرف الكبيرة والصغيرة: episode لا تطابق Episode. اكتب ‎[Ee]pisode‎ أو اكتب الصيغتين.\n\nوالمقطع الذي يتخطاه الفلتر يُعدّ مُشاهَداً إلى الأبد، فإن أزلت الفلتر لاحقاً نُزِّل ما يُنشر بعد ذلك فقط، لا ما تخطّاه.';

  @override
  String get titleFilterHelper =>
      'لعدة كلمات افصل بينها بـ | ، واتركه فارغاً لتنزيل كل شيء.';

  @override
  String get titleFilterHint => 'مثال: الحلقة';

  @override
  String get titleLabel => 'العنوان';

  @override
  String totalDuration(Object duration) {
    return 'الإجمالي: $duration';
  }

  @override
  String get tourAiBody =>
      'لخّص المقطع واسأله وترجمه، واقرأ ما كُتب على شاشته. لا يعمل شيء منها حتى تفعّله بمفتاحك، والتطبيق كامل بدونها.';

  @override
  String get tourAiTitle => 'ميزات الذكاء الاصطناعي، إن أردتها';

  @override
  String get tourAllChanges => 'كل التغييرات';

  @override
  String get tourAskBody =>
      'اكتب سؤالك، ويأتيك الجواب من كلام المقطع نفسه مع موضعه.';

  @override
  String get tourAskTitle => 'اسأل المقطع';

  @override
  String get tourAssistantBody =>
      'اسأل Claude Desktop عن مكتبتك كلها، بلا مفتاح API.';

  @override
  String get tourAssistantTitle => 'اربط مساعدك';

  @override
  String tourCount(int n, int total) {
    return '$n / $total';
  }

  @override
  String get tourKeyBody =>
      'دقيقتان بمفتاح من مزوّد تختاره. المفتاح يبقى على جهازك، وزرٌّ واحد يوقف كل شيء متى شئت.';

  @override
  String get tourKeyTitle => 'إن أردت تجربتها';

  @override
  String get tourNew => 'جديد';

  @override
  String get tourScreenBody =>
      'الروابط والأوامر المكتوبة في المقطع، جاهزة للنسخ.';

  @override
  String get tourScreenTitle => 'نص الشاشة';

  @override
  String get tourSkip => 'تخطَّ';

  @override
  String get tourSummaryBody =>
      'أهم ما قيل في المقطع نقاطاً، وكل نقطة تأخذك إلى لحظتها.';

  @override
  String get tourSummaryTitle => 'ملخص في ثوانٍ';

  @override
  String get tourTagsBody => 'وسم لكل مقطع من موضوعه، تُبقيه أو تزيله بنقرة.';

  @override
  String get tourTagsTitle => 'وسوم تلقائية';

  @override
  String get tourTranslateBody =>
      'مقطع بلا ترجمة؟ يُكتب ما قيل فيه ويُترجم إلى لغتك، وتظهر الترجمة فوق الفيديو.';

  @override
  String get tourTranslateBodyComputer =>
      'المقطع بلا ترجمة يُفرَّغ على هذا الكمبيوتر ويُترجم إلى لغتك، وتظهر الترجمة فوق الفيديو.';

  @override
  String get tourTranslateTitle => 'ترجمة وتفريغ';

  @override
  String get tourTryNow => 'جرّب الآن';

  @override
  String get transcript => 'النص';

  @override
  String get transcriptApproxTiming => 'التوقيت تقريبي';

  @override
  String get transcriptFind => 'ابحث في النص';

  @override
  String get transcriptFull => 'النص الكامل';

  @override
  String transcriptMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موضع',
      many: '$count موضعاً',
      few: '$count مواضع',
      two: 'موضعان',
      one: 'موضع واحد',
      zero: 'لا مواضع',
    );
    return '$_temp0';
  }

  @override
  String get transcriptNextMatch => 'الموضع التالي';

  @override
  String get transcriptPeekHint => 'اضغط للنص كاملاً';

  @override
  String get transcriptPreviousMatch => 'الموضع السابق';

  @override
  String get transcriptRefetch => 'أعد جلب النص';

  @override
  String get transcriptRefetchDone => 'جُلب النص من جديد.';

  @override
  String get transcriptRefetchHint =>
      'حذفتَ نص هذا المقطع، فلا يُجلب من تلقاء نفسه.';

  @override
  String get transcriptRefetchNone => 'لا يجد السيرفر نصاً لهذا المقطع.';

  @override
  String transcriptSaidMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قيلت $count مرة أخرى',
      many: 'قيلت $count مرة أخرى',
      few: 'قيلت $count مرات أخرى',
      two: 'قيلت مرتين أخريين',
      one: 'قيلت مرة أخرى',
    );
    return '$_temp0';
  }

  @override
  String get transcriptSwitchLanguage => 'بدّل لغة النص';

  @override
  String transcriptsClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع',
      many: '$count مقطعاً',
      few: '$count مقاطع',
      two: 'مقطعان',
      one: 'مقطع واحد',
      zero: 'لا مقاطع بعد',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsDeleteAll => 'حذف الكل';

  @override
  String get transcriptsDeleteBody =>
      'تُحذف من هذا الجوال، ومن أجهزتك الأخرى عند مزامنتها التالية، ولا يعيدها إلا ملف صدّرته.';

  @override
  String get transcriptsDeleteTitle => 'حذف كل النصوص؟';

  @override
  String transcriptsDisableBody(String size) {
    return 'النصوص المحفوظة ($size) تبقى في هذا الجوال ما لم تحذفها.';
  }

  @override
  String get transcriptsDisableTitle => 'إيقاف البحث داخل المقاطع؟';

  @override
  String get transcriptsEnable => 'تفعيل';

  @override
  String get transcriptsEnableBody =>
      'حين تضيف مقطع يوتيوب، يجلب التطبيق نصّه من سيرفرك قبل تنزيله، بلغة التطبيق وبالإنجليزية، وقد يستغرق ذلك حتى 40 ثانية، ثم يحفظه في هذا الجوال وحده. أما المقاطع الموجودة في مكتبتك فلا تُشمل إلا إن كان سيرفرك يحفظ ملف الترجمة بجانب كل منها (يشرح دليل الإعداد طريقة ذلك). ويمكنك إيقاف الميزة متى شئت.';

  @override
  String get transcriptsExport => 'تصدير';

  @override
  String transcriptsExported(Object path) {
    return 'حُفظت النصوص في: $path';
  }

  @override
  String get transcriptsHelp =>
      'يحفظ التطبيق ما يُقال في كل مقطع يوتيوب تضيفه، فيبحث بحث المكتبة في كلام مقاطعك لا في عناوينها وحدها.\n\nيُجلب الكلام من سيرفرك قبيل التنزيل ويُحفظ في هذا الجوال، ولا تشمله النسخة الاحتياطية الكاملة. لنقله إلى جوال آخر استعمل «تصدير» هنا و«استيراد» هناك، والاستيراد يضيف إلى الموجود ولا يحذف شيئاً.\n\nوإن ضبطت سيرفرك ليحفظ ملف الترجمة بجانب كل مقطع (سطر واحد في إعداداته يشرحه دليل الإعداد)، شُمل كل ما ينزّله من ذلك الحين، بما فيه مقاطع الاشتراكات والمواقع الأخرى، إذ يقرأ التطبيق تلك الملفات تلقائياً بلغة التطبيق وبالإنجليزية.';

  @override
  String get transcriptsImport => 'استيراد';

  @override
  String get transcriptsImportInvalid => 'هذا الملف لا يحوي نصوصاً.';

  @override
  String transcriptsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استُورد $count نص',
      many: 'استُورد $count نصاً',
      few: 'استُورد $count نصوص',
      two: 'استُورد نصّان',
      one: 'استُورد نص واحد',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsKeep => 'إيقاف والاحتفاظ بالنصوص';

  @override
  String get transcriptsManage => 'إدارة النصوص';

  @override
  String get transcriptsManageAfter => 'بعدها';

  @override
  String get transcriptsManageAll => 'الكل';

  @override
  String get transcriptsManageAssistant => 'ترجمة المساعد';

  @override
  String transcriptsManageCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملخص بُنيت عليها.',
      many: '$count ملخصاً بُنيت عليها.',
      few: '$count ملخصات بُنيت عليها.',
      two: 'ملخصان بُنيا عليها.',
      one: 'ملخص واحد بُني عليها.',
    );
    return '$_temp0';
  }

  @override
  String transcriptsManageCardsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملخص',
      many: '$count ملخصاً',
      few: '$count ملخصات',
      two: 'ملخصان',
      one: 'ملخص واحد',
    );
    return '$_temp0';
  }

  @override
  String transcriptsManageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نص',
      many: '$count نصاً',
      few: '$count نصوص',
      two: 'نصان',
      one: 'نص واحد',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsManageDeleteDots => 'احذف…';

  @override
  String transcriptsManageDeleteGo(String texts) {
    return 'احذف $texts';
  }

  @override
  String get transcriptsManageDeleteOne => 'احذف هذا النص';

  @override
  String get transcriptsManageDeleteThese => 'احذف هذه النصوص…';

  @override
  String transcriptsManageDeleteTitle(String texts) {
    return 'أتحذف $texts؟';
  }

  @override
  String transcriptsManageDeleted(String texts) {
    return 'حُذف $texts.';
  }

  @override
  String transcriptsManageDeletedWith(String texts, String cards) {
    return 'حُذف $texts، ومعها $cards.';
  }

  @override
  String transcriptsManageDerived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ترجمة مشتقة منها، وتُعلَّم «أصلها حُذف».',
      many: '$count ترجمةً مشتقة منها، وتُعلَّم «أصلها حُذف».',
      few: '$count ترجمات مشتقة منها، وتُعلَّم «أصلها حُذف».',
      two: 'ترجمتان مشتقتان منها، وتُعلَّمان «أصلها حُذف».',
      one: 'ترجمة واحدة مشتقة منها، وتُعلَّم «أصلها حُذف».',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsManageEmptyBody =>
      'حين يُحفظ نص لمقطع، يظهر هنا عدده وحجمه ومصدره.';

  @override
  String get transcriptsManageEmptyTitle => 'لا نصوص بعد';

  @override
  String get transcriptsManageExportFirst => 'صدّرها أولاً';

  @override
  String transcriptsManageForClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لـ $count مقطع',
      many: 'لـ $count مقطعاً',
      few: 'لـ $count مقاطع',
      two: 'لمقطعين',
      one: 'لمقطع واحد',
    );
    return '$_temp0';
  }

  @override
  String transcriptsManageHere(String size) {
    return '$size على هذا الجوال';
  }

  @override
  String get transcriptsManageHint =>
      'كم نصاً من كل مصدر ولغة ونموذج، وحذف ما تختاره منها.';

  @override
  String get transcriptsManageLanguage => 'اللغة';

  @override
  String get transcriptsManageMachine => 'احذف كل النصوص الآلية';

  @override
  String get transcriptsManageMachineHint => 'نصوص المنصة تبقى.';

  @override
  String transcriptsManageMachineValue(String texts, String size) {
    return 'التفريغ الآلي والترجمة الآلية: $texts · $size';
  }

  @override
  String transcriptsManageMore(int count) {
    return 'و$count غيرها.';
  }

  @override
  String get transcriptsManageNoModel => 'نموذج غير مسمّى';

  @override
  String get transcriptsManageOnePerLanguage =>
      'قد يكون للمقطع الواحد أكثر من نص، نص لكل لغة ومصدر.';

  @override
  String get transcriptsManageOrphan => 'أصلها حُذف';

  @override
  String get transcriptsManagePick =>
      'اختر مصدراً أو نموذجاً لترى نصوصه وتحذف منها ما تشاء.';

  @override
  String get transcriptsManagePlatform => 'من المنصة';

  @override
  String get transcriptsManagePlatformAfter =>
      'لا يجد البحث ما قيل في هذه المقاطع، ولا تُجلب نصوصها ثانيةً من تلقاء نفسها.';

  @override
  String transcriptsManagePlatformStays(int count) {
    return 'نصوص المنصة كلها ($count) وملخصاتها.';
  }

  @override
  String get transcriptsManageShowAll => 'اعرض الكل';

  @override
  String get transcriptsManageSize => 'الحجم';

  @override
  String get transcriptsManageSource => 'المصدر';

  @override
  String get transcriptsManageSpeech => 'تفريغ آلي';

  @override
  String get transcriptsManageStays => 'يبقى';

  @override
  String get transcriptsManageTexts => 'النصوص';

  @override
  String get transcriptsManageTranslation => 'ترجمة آلية';

  @override
  String get transcriptsManageWhere => 'أين';

  @override
  String get transcriptsManageWhereValue =>
      'من هذا الجوال، ومن أجهزتك الأخرى عند مزامنتها التالية.';

  @override
  String get transcriptsManageWith => 'ومعها';

  @override
  String get transcriptsSaidInside => 'قيل داخل المقاطع';

  @override
  String get transcriptsSearch => 'البحث داخل المقاطع';

  @override
  String get transcriptsSearchHelp =>
      'يحفظ ما يُقال في كل مقطع يوتيوب تضيفه، لتبحث في كلامه لا في عنوانه وحده.';

  @override
  String get transcriptsStopAndDelete => 'إيقاف وحذف';

  @override
  String get translateAdd => 'ترجمة';

  @override
  String translateBusy(String language, String percent) {
    return 'تجري الترجمة إلى $language: $percent٪';
  }

  @override
  String translateCostValue(String tokens) {
    return 'نحو $tokens توكن. الترجمة أغلى الأعمال: مخرجها بحجم مدخلها.';
  }

  @override
  String translateDoneBefore(String done, String total) {
    return 'سبقت ترجمة بعض الأسطر ($done من $total)، ويُرسل الباقي وحده.';
  }

  @override
  String get translateFactCost => 'الكلفة';

  @override
  String get translateFactFrom => 'من';

  @override
  String get translateFactModel => 'النموذج';

  @override
  String get translateFactSent => 'ما يُرسل';

  @override
  String get translateFirst => 'اللغة المقترحة أولاً';

  @override
  String get translateFirstHint => 'وتختار غيرها عند كل طلب، من ثلاثين لغة.';

  @override
  String translateFirstValue(String language) {
    return '$language · لغة الواجهة';
  }

  @override
  String get translateFromPlatform => 'نص المنصة';

  @override
  String get translateFromSpeech => 'تفريغ آلي';

  @override
  String translateFromValue(String source, String language) {
    return '$source ($language)';
  }

  @override
  String get translateGo => 'ترجم';

  @override
  String get translateGoOn => 'أكمل';

  @override
  String get translateInterface => 'لغة الواجهة';

  @override
  String get translateLanguageTitle => 'ترجم إلى';

  @override
  String translateLastFailed(String reason) {
    return 'توقفت المحاولة السابقة: $reason';
  }

  @override
  String get translateMachine => 'آلية';

  @override
  String get translateMachineTrack => 'ترجمة آلية';

  @override
  String get translateNoModel => 'اختر نموذجاً للترجمة في صفحة المزوّد أولاً.';

  @override
  String get translateNoteEach =>
      'لا تبدأ ترجمة إلا بطلبك، مقطعاً مقطعاً، وتُعرض كلفتها قبل البدء.';

  @override
  String get translateNoteMarked =>
      'المسار المترجم يُعلَّم «آلية» بين اللغات، ولا يمسّ نص المنصة ولا يحلّ محله.';

  @override
  String get translateNoteNoText =>
      'المقطع الذي لا نص له لا يُترجم قبل أن يُفرَّغ.';

  @override
  String get translateOffHint => 'متوقفة: لا يظهر «ترجم إلى…».';

  @override
  String get translateOffHintPhone => 'متوقفة: لا يظهر «ترجمة».';

  @override
  String get translateOther => 'لغة أخرى…';

  @override
  String translateResume(String language, String done, String total) {
    return '$language · الأسطر المترجمة: $done من $total · أكمل';
  }

  @override
  String translateRunning(String language, String percent) {
    return '$language · تُرجم $percent٪ · أوقف';
  }

  @override
  String get translateSentValue =>
      'جُمل النص مرقّمة، بلا توقيتها. التوقيت لا يغادر جهازك.';

  @override
  String translateSourceLine(String language, String model, String date) {
    return 'ترجمة آلية من $language · $model · $date';
  }

  @override
  String translateStopped(String language, String done, String total) {
    return '$language: الأسطر المترجمة $done من $total';
  }

  @override
  String get translateSwitchHint =>
      'يظهر «ترجم إلى…» في ذيل «خيارات الترجمة» في المشغّل.';

  @override
  String get translateSwitchHintPhone =>
      'يظهر «ترجمة» بجانب أزرار اللغة في ورقة النص.';

  @override
  String get translateTerms => 'مصطلحات لا تُترجم';

  @override
  String get translateTermsExample => 'RAG، kubectl، nginx';

  @override
  String get translateTermsHint =>
      'تُرفق بكل طلب ترجمة وتبقى كما هي في النص المترجم. افصل بينها بفواصل.';

  @override
  String translateTitle(String language) {
    return 'ترجمة هذا المقطع إلى $language';
  }

  @override
  String translateTo(String language) {
    return 'ترجم إلى $language';
  }

  @override
  String get translateToOther => 'ترجم إلى لغة أخرى…';

  @override
  String translateTokens(String tokens) {
    return 'نحو $tokens توكن';
  }

  @override
  String get tryAgain => 'حاول مرة أخرى';

  @override
  String get undo => 'تراجع';

  @override
  String get unfollow => 'إلغاء المتابعة';

  @override
  String unfollowConfirm(String name) {
    return 'إلغاء متابعة $name؟';
  }

  @override
  String get unfollowConfirmBody =>
      'سينسى السيرفر المقاطع التي سبق أن رآها من هذه القناة. فإن تابعتها لاحقاً عُدَّ كل ما عليها حينها مُشاهَداً، ولن يُنزَّل ما فاتك. أما الإيقاف المؤقت فيحفظ هذا السجل.';

  @override
  String get unlockTouch => 'فك القفل';

  @override
  String get unpinPlaylist => 'إلغاء التثبيت';

  @override
  String get upNext => 'التالي';

  @override
  String upNextIn(String name) {
    return 'التالي في «$name»';
  }

  @override
  String get updateAllowInstallBody =>
      'يطلب أندرويد إذنك قبل أن يثبّت التطبيق تحديثاته بنفسه. امنحه مرة واحدة من إعدادات النظام، ثم عد واضغط «تثبيت».';

  @override
  String get updateAllowInstallTitle => 'السماح بتثبيت التحديثات';

  @override
  String get updateAvailable => 'يتوفّر تحديث';

  @override
  String get updateCheckFailed => 'تعذّر التحقق من التحديثات';

  @override
  String get updateChecking => 'جارٍ التحقق…';

  @override
  String get updateCredentials => 'تحديث بيانات الدخول';

  @override
  String get updateDownloadFailed => 'تعذّر تنزيل التحديث';

  @override
  String get updateDownloading => 'جارٍ تنزيل التحديث…';

  @override
  String get updateFailedToStart => 'تعذّر فتح شاشة التثبيت';

  @override
  String get updateInstall => 'تثبيت';

  @override
  String get updateLater => 'لاحقاً';

  @override
  String get updateNever => 'لم يحدث بعد';

  @override
  String get updateNoticeBody => 'افتح التطبيق لتثبيته.';

  @override
  String get updateNow => 'تنزيل التحديث';

  @override
  String get updateOpenSystemSettings => 'فتح الإعدادات';

  @override
  String get updateReady => 'جاهز للتثبيت';

  @override
  String updateSizeMb(String size) {
    return '$size ميغابايت';
  }

  @override
  String get updateSkipVersion => 'تخطّي هذا الإصدار';

  @override
  String get updateUpToDate => 'لديك أحدث إصدار';

  @override
  String updateVersionAvailable(String version) {
    return 'الإصدار $version متاح';
  }

  @override
  String get updateWhatsNew => 'ما الجديد';

  @override
  String get updates => 'التحديثات';

  @override
  String get username => 'اسم المستخدم';

  @override
  String get version => 'الإصدار';

  @override
  String get videoAdded => 'أُضيف إلى القائمة';

  @override
  String get videoPlayer => 'مشغّل الفيديو';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get viewAllInPlaylists => 'عرض الكل';

  @override
  String get viewCards => 'بطاقات';

  @override
  String get viewGrid => 'شبكة';

  @override
  String get viewList => 'قائمة';

  @override
  String get viewMode => 'العرض';

  @override
  String get waitingForWifi => 'بانتظار Wi‑Fi';

  @override
  String get whatsNewGotIt => 'حسناً';

  @override
  String get whatsNewReleasePage => 'صفحة الإصدار';

  @override
  String get whatsNewThisVersion => 'الجديد في هذا الإصدار';

  @override
  String whatsNewTitle(String version) {
    return 'الجديد في الإصدار $version';
  }

  @override
  String get whatsNewUnavailable =>
      'ما تغيّر في هذا الإصدار تجده في صفحة الإصدار.';

  @override
  String get wifiOnly => 'التحميل عبر Wi‑Fi فقط';

  @override
  String get wifiOnlyHelp =>
      'لا تُسحب الملفات إلى جهازك عبر بيانات الجوّال، بل تنتظر المهام وتُستأنف تلقائياً عند الاتصال بشبكة Wi‑Fi.';

  @override
  String get yourChannels => 'قنواتك';

  @override
  String get yourChannelsHint => 'تابعتها من الإعدادات أو من المشغّل';

  @override
  String get yourLibrary => 'مكتبتك';

  @override
  String get yourPlaylists => 'قوائمك';

  @override
  String get yourTags => 'وسومك';

  @override
  String get ytdlpCredit => 'أداة التنزيل التي يعتمد عليها MeTube';
}
