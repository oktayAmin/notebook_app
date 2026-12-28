import 'package:flutter/foundation.dart';

/// Immutable application settings persisted across sessions.
@immutable
class AppSettings {
  const AppSettings({
    this.fontId = 'vazirmatn',
    this.fontSizeId = 'medium',
    this.appColorId = 'blue',
    this.listBgId = 'soft_gray',
    this.noteBgId = 'white',
    this.confirmBeforeSave = false,
    this.showDateTime = true,
    this.showTitleInList = true,
    this.showTitleCharCount = false,
    this.isDarkMode = false,
  });

  final String fontId;
  final String fontSizeId;
  final String appColorId;
  final String listBgId;
  final String noteBgId;
  final bool confirmBeforeSave;
  final bool showDateTime;
  final bool showTitleInList;
  final bool showTitleCharCount;
  final bool isDarkMode;

  AppSettings copyWith({
    String? fontId,
    String? fontSizeId,
    String? appColorId,
    String? listBgId,
    String? noteBgId,
    bool? confirmBeforeSave,
    bool? showDateTime,
    bool? showTitleInList,
    bool? showTitleCharCount,
    bool? isDarkMode,
  }) {
    return AppSettings(
      fontId: fontId ?? this.fontId,
      fontSizeId: fontSizeId ?? this.fontSizeId,
      appColorId: appColorId ?? this.appColorId,
      listBgId: listBgId ?? this.listBgId,
      noteBgId: noteBgId ?? this.noteBgId,
      confirmBeforeSave: confirmBeforeSave ?? this.confirmBeforeSave,
      showDateTime: showDateTime ?? this.showDateTime,
      showTitleInList: showTitleInList ?? this.showTitleInList,
      showTitleCharCount: showTitleCharCount ?? this.showTitleCharCount,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fontId': fontId,
      'fontSizeId': fontSizeId,
      'appColorId': appColorId,
      'listBgId': listBgId,
      'noteBgId': noteBgId,
      'confirmBeforeSave': confirmBeforeSave,
      'showDateTime': showDateTime,
      'showTitleInList': showTitleInList,
      'showTitleCharCount': showTitleCharCount,
      'isDarkMode': isDarkMode,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      fontId: (json['fontId'] as String?) ?? 'vazirmatn',
      fontSizeId: (json['fontSizeId'] as String?) ?? 'medium',
      appColorId: (json['appColorId'] as String?) ?? 'blue',
      listBgId: (json['listBgId'] as String?) ?? 'soft_gray',
      noteBgId: (json['noteBgId'] as String?) ?? 'white',
      confirmBeforeSave: (json['confirmBeforeSave'] as bool?) ?? false,
      showDateTime: (json['showDateTime'] as bool?) ?? true,
      showTitleInList: (json['showTitleInList'] as bool?) ?? true,
      showTitleCharCount: (json['showTitleCharCount'] as bool?) ?? false,
      isDarkMode: (json['isDarkMode'] as bool?) ?? false,
    );
  }
}
