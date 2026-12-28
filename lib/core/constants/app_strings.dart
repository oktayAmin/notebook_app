/// Centralized UI strings for the entire application.
/// Changing a string here updates every screen and component that uses it.
abstract final class AppStrings {
  static const String appName = 'فارسی نوت';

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

  // Editor screen
  static const String createNoteTitle = 'ایجاد یادداشت';
  static const String editNoteTitle = 'ویرایش یادداشت';
  static const String noteTitleLabel = 'تیتر';
  static const String noteTitleHint = 'عنوان یادداشت را بنویسید...';
  static const String noteContentLabel = 'متن';
  static const String noteContentHint = 'متن یادداشت را اینجا بنویسید...';
  static const String saveTooltip = 'ذخیره';
  static const String backAndSaveTooltip = 'بازگشت';
  static const String titleCharCountPrefix = 'تعداد کاراکتر تیتر: ';
  static const String saveConfirmTitle = 'ذخیره یادداشت';
  static const String saveConfirmMessage =
      'آیا مایل به ذخیره تغییرات این یادداشت هستید؟';
  static const String saveButton = 'ذخیره';
  static const String discardButton = 'ذخیره نکن';
  static const String cancelButton = 'انصراف';
  static const String deleteConfirmTitle = 'حذف یادداشت';
  static const String deleteConfirmMessage =
      'آیا از حذف این یادداشت مطمئن هستید؟';

  // Settings screen
  static const String settingsTitle = 'تنظیمات';
  static const String fontSettingsSection = 'تنظیمات فونت';
  static const String fontFamilyTitle = 'نوع فونت';
  static const String fontSizeTitle = 'اندازه فونت';

  static const String backgroundSettingsSection = 'تنظیمات پس زمینه';
  static const String appThemeColorTitle = 'پس زمینه برنامه';
  static const String noteBackgroundColorTitle = 'پس زمینه متن';

  static const String displayAndSaveSection = 'تنظیمات نمایش و ذخیره متن';
  static const String confirmBeforeSaveTitle = 'پرسیدن قبل از ذخیره متن';
  static const String showDateTimeTitle = 'نمایش تاریخ / زمان';
  static const String showTitleInListTitle = 'نمایش تیتر';
  static const String showTitleCharCountTitle = 'نمایش تعداد نویسه‌های تیتر';
  static const String darkModeTitle = 'حالت شب (تم تیره)';
}
