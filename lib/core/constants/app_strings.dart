/// Centralized UI strings for the entire application.
/// Changing a string here updates every screen and component that uses it.
abstract final class AppStrings {
  static const String appName = 'فارسی نوت';
  static const String appTagline = 'دفترچه یادداشت هوشمند و پیشرفته';

  // Home screen
  static const String emptyNotesMessage = 'یادداشتی وارد نشده است';
  static const String emptyNotesHint =
      'برای ایجاد یادداشت جدید، دکمه + را لمس کنید.';
  static const String emptySearchTitle = 'یادداشتی پیدا نشد';
  static const String emptySearchHint = 'عبارت دیگری را جستجو کنید.';
  static const String searchHint = 'جستجو در یادداشت‌ها...';
  static const String searchTooltip = 'جستجو';
  static const String closeSearchTooltip = 'بستن جستجو';
  static const String settingsTooltip = 'تنظیمات';
  static const String newNoteTooltip = 'یادداشت جدید';
  static const String pinnedSectionTitle = 'سنجاق‌شده‌ها';
  static const String otherNotesSectionTitle = 'سایر یادداشت‌ها';
  static const String untitledNote = 'بدون تیتر';
  static const String pinAction = 'سنجاق کردن';
  static const String unpinAction = 'برداشتن سنجاق';
  static const String deleteAction = 'حذف';
  static const String shareAction = 'اشتراک‌گذاری';
  static const String noteDeletedMessage = 'یادداشت حذف شد';
  static const String undoAction = 'بازگردانی';

  // Editor screen & Gutenberg-style blocks
  static const String createNoteTitle = 'ایجاد یادداشت';
  static const String editNoteTitle = 'ویرایش یادداشت';
  static const String noteTitleLabel = 'تیتر';
  static const String noteTitleHint = 'عنوان یادداشت را بنویسید...';
  static const String noteContentLabel = 'محتوا (بلوک‌ها)';
  static const String paragraphHint = 'متن خود را بنویسید...';
  static const String headingHint = 'عنوان بخش...';
  static const String checklistHint = 'آیتم چک‌لیست...';
  static const String quoteHint = 'نقل‌قول یا نکته مهم...';
  static const String imageCaptionHint = 'توضیح تصویر (اختیاری)...';
  static const String saveTooltip = 'ذخیره';
  static const String backAndSaveTooltip = 'بازگشت';
  static const String titleCharCountPrefix = 'تعداد کاراکتر تیتر: ';
  static const String saveConfirmTitle = 'ذخیره یادداشت';
  static const String saveConfirmMessage =
      'آیا مایل به ذخیره تغییرات این یادداشت هستید؟';
  static const String saveButton = 'ذخیره';
  static const String discardButton = 'ذخیره نکن';
  static const String cancelButton = 'انصراف';
  static const String okButton = 'تایید';
  static const String deleteConfirmTitle = 'حذف یادداشت';
  static const String deleteConfirmMessage =
      'آیا از حذف این یادداشت مطمئن هستید؟';

  // Block types & toolbar
  static const String addBlockLabel = 'افزودن بلوک';
  static const String blockParagraph = 'متن';
  static const String blockHeading = 'تیتر بخش';
  static const String blockChecklist = 'چک‌لیست';
  static const String blockImage = 'تصویر';
  static const String blockQuote = 'نقل‌قول';
  static const String blockDivider = 'جداکننده';
  static const String moveUpTooltip = 'انتقال به بالا';
  static const String moveDownTooltip = 'انتقال به پایین';
  static const String removeBlockTooltip = 'حذف بلوک';

  // Voice input
  static const String voiceInputLabel = 'تایپ صوتی';
  static const String voiceListeningLabel =
      'در حال شنیدن... (روی فیلد دلخواه بزنید یا متوقف کنید)';
  static const String voiceUnavailableMessage =
      'تشخیص گفتار روی این دستگاه در دسترس نیست یا مجوز میکروفون داده نشده است.';
  static const String addImageLabel = 'افزودن عکس';
  static const String imageSourceTitle = 'انتخاب تصویر';
  static const String pickFromGallery = 'انتخاب از گالری';
  static const String takeFromCamera = 'گرفتن عکس با دوربین';
  static const String cardColorLabel = 'رنگ کارت';
  static const String insertTimestampLabel = 'زمان';
  static const String imageCountSuffix = ' تصویر';

  // Settings screen
  static const String settingsTitle = 'تنظیمات';
  static const String fontSettingsSection = 'تنظیمات فونت';
  static const String fontFamilyTitle = 'نوع فونت';
  static const String fontSizeTitle = 'اندازه فونت';

  static const String backgroundSettingsSection = 'تنظیمات پس زمینه';
  static const String appThemeColorTitle = 'رنگ اکشن‌بار و استاتوس‌بار';
  static const String listBackgroundColorTitle = 'پس زمینه لیست یادداشت‌ها';
  static const String noteBackgroundColorTitle = 'رنگ کارت و پس زمینه متن';

  static const String displayAndSaveSection = 'تنظیمات نمایش و ذخیره متن';
  static const String confirmBeforeSaveTitle = 'پرسیدن قبل از ذخیره متن';
  static const String showDateTimeTitle = 'نمایش تاریخ / زمان';
  static const String showTitleInListTitle = 'نمایش تیتر';
  static const String showTitleCharCountTitle = 'نمایش تعداد نویسه‌های تیتر';
  static const String darkModeTitle = 'حالت شب (تم تیره)';

  // Security & Lock
  static const String securitySection = 'امنیت و قفل برنامه';
  static const String appLockTitle = 'قفل با رمز عبور';
  static const String appLockEnabledSubtitle = 'قفل برنامه فعال است';
  static const String appLockDisabledSubtitle = 'برای محافظت از یادداشت‌ها رمز بگذارید';
  static const String changePasswordTitle = 'تغییر رمز عبور';
  static const String removePasswordTitle = 'حذف رمز عبور';
  static const String setPasswordTitle = 'تنظیم رمز عبور و سوال محرمانه';
  static const String passwordLabel = 'رمز عبور (حداقل ۴ کاراکتر)';
  static const String confirmPasswordLabel = 'تکرار رمز عبور';
  static const String secretQuestionLabel = 'سوال محرمانه (برای بازیابی رمز)';
  static const String secretAnswerLabel = 'پاسخ سوال محرمانه';
  static const String passwordMismatchError = 'رمز عبور و تکرار آن یکسان نیستند.';
  static const String passwordTooShortError = 'رمز عبور باید حداقل ۴ کاراکتر باشد.';
  static const String emptySecretFieldsError = 'لطفاً سوال و پاسخ محرمانه را وارد کنید.';
  static const String recoveryCodeTitle = 'کد بازیابی آفلاین شما';
  static const String recoveryCodeDescription =
      'این کد را در جای امنی یادداشت یا کپی کنید. اگر روزی هم رمز عبور و هم پاسخ سوال محرمانه را فراموش کردید، با این کد می‌توانید بدون اینترنت وارد برنامه شوید:';
  static const String copyCodeButton = 'کپی کد بازیابی';
  static const String codeCopiedMessage = 'کد بازیابی کپی شد';
  static const String viewRecoveryCodeTitle = 'مشاهده کد بازیابی آفلاین';

  // Lock screen
  static const String lockScreenTitle = 'برنامه قفل است';
  static const String lockScreenSubtitle = 'برای دسترسی به یادداشت‌ها رمز عبور را وارد کنید';
  static const String enterPasswordHint = 'رمز عبور...';
  static const String unlockButton = 'باز کردن قفل';
  static const String wrongPasswordError = 'رمز عبور اشتباه است.';
  static const String forgotPasswordButton = 'فراموشی رمز عبور';
  static const String recoverWithQuestionTitle = 'بازیابی با سوال محرمانه';
  static const String recoverWithCodeTitle = 'بازیابی با کد پشتیبان آفلاین';
  static const String wrongAnswerError = 'پاسخ وارد شده صحیح نیست.';
  static const String wrongRecoveryCodeError = 'کد بازیابی صحیح نیست.';
  static const String newPasswordLabel = 'رمز عبور جدید';
  static const String resetPasswordSuccess = 'رمز عبور با موفقیت تغییر یافت.';

  // Backup & Restore + Cloud
  static const String backupSection = 'پشتیبان‌گیری، بازگردانی و کلود';
  static const String exportBackupTitle = 'خروجی و پشتیبان‌گیری (JSON)';
  static const String exportBackupSubtitle =
      'ذخیره و اشتراک‌گذاری تمام یادداشت‌ها، بلوک‌ها و تنظیمات';
  static const String restoreBackupTitle = 'بازگردانی از فایل پشتیبان';
  static const String restoreBackupSubtitle =
      'بازیابی یادداشت‌ها و تنظیمات از فایل بکاپ';
  static const String googleCloudBackupTitle = 'ارسال بکاپ به گوگل درایو / کلود';
  static const String googleCloudBackupSubtitle =
      'ذخیره فایل بکاپ در Google Drive یا فضای ابری';
  static const String backupSuccessPrefix = 'پشتیبان‌گیری آماده شد: ';
  static const String restoreSuccessPrefix = 'تعداد یادداشت‌های بازگردانی شده: ';
  static const String restoreInvalidFileError =
      'فایل انتخاب‌شده معتبر نیست یا فرمت بکاپ ندارد.';

  // Categories & Dribbble UI
  static const String welcomeHeader = 'سلام، خوش آمدید 👋';
  static const String allCategory = 'همه';
  static const String navNotes = 'یادداشت‌ها';
  static const String navPinned = 'سنجاق‌شده‌ها';
  static const String navAiAgent = 'ایجنت هوشمند';
  static const String navSettings = 'تنظیمات';
  static const String categoryLabel = 'دسته‌بندی';
  static const String addNewItemLabel = '+ افزودن مورد جدید';

  // AI Providers & Agent
  static const String aiSectionTitle = 'هوش مصنوعی و ایجنت یادداشت‌ها';
  static const String aiSettingsTitle = 'تنظیمات API هوش مصنوعی';
  static const String aiSettingsSubtitle =
      'اتصال GPT، Claude، Gemini و APIهای سفارشی';
  static const String activeAiProviderTitle = 'سرویس‌دهنده فعال';
  static const String apiKeyLabel = 'کلید API (API Key)';
  static const String modelNameLabel = 'نام مدل (Model)';
  static const String modelListLabel = 'انتخاب از لیست مدل‌ها';
  static const String addCustomModelHint = 'افزودن مدل جدید با نام';
  static const String addModelButton = 'افزودن';
  static const String baseUrlLabel = 'آدرس سرور (Base URL)';
  static const String aiConfiguredBadge = 'متصل';
  static const String aiNotConfiguredBadge = 'نیاز به کلید';
  static const String aiAgentTitle = 'ایجنت هوشمند یادداشت‌ها';
  static const String aiAgentWelcome =
      'سلام! من تمام یادداشت‌ها و روند آن‌ها را می‌خوانم. هر سوالی درباره یادداشت‌ها، چک‌لیست‌ها یا خلاصه کارهایت داری بپرس.';
  static const String aiAgentInputHint =
      'سوال خود را درباره یادداشت‌ها بپرسید...';
  static const String aiNoKeyWarning =
      'هنوز کلید API تنظیم نشده است. از بخش تنظیمات وارد «تنظیمات API هوش مصنوعی» شوید.';
  static const String aiSaveAsNoteTooltip = 'ذخیره پاسخ به عنوان یادداشت';
  static const String aiSavedAsNoteMessage = 'پاسخ به عنوان یادداشت جدید ذخیره شد';
  static const String aiPromptSummary = 'خلاصه روند یادداشت‌های من چیه؟';
  static const String aiPromptTodo = 'کارهای انجام‌نشده چک‌لیست‌ها چین؟';
  static const String aiPromptInsights = 'مهم‌ترین نکات یادداشت‌هام چیه؟';
  static const String undoTooltip = 'بازگشت (Undo)';
  static const String redoTooltip = 'انجام مجدد (Redo)';
  static const String fetchModelsButton = 'دریافت مدل‌ها از API Key';
  static const String fetchingModelsLabel = 'در حال دریافت...';
  static const String fetchedModelsSuccess = 'مدل‌های فعال از سرور دریافت شدند';
  static const String newChatTooltip = 'گفتگوی جدید';
  static const String chatHistoryTitle = 'لیست گفتگوها';
  static const String emptyChatHistory = 'هنوز گفتگویی ذخیره نشده است';
  static const String deleteChatTooltip = 'حذف گفتگو';
}
