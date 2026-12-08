import 'package:flutter/foundation.dart';

import '../core/utils/error_messages.dart';
import '../database/database_helper.dart';
import '../models/app_settings_model.dart';

/// مزوّد إعدادات التطبيق (settings state provider).
///
/// يحمل صف الإعدادات الوحيد (اسم أمين المخزن، توقيعه الافتراضي، بيانات ترويسة
/// المصنع) ويوفّر تحديثه مع إعادة القراءة من قاعدة البيانات بعد كل حفظ.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({DatabaseHelper? databaseHelper})
      : _database = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _database;

  AppSettings _settings = AppSettings.defaults();
  bool _isLoading = false;
  String? _errorMessage;

  /// الإعدادات الحالية.
  AppSettings get settings => _settings;

  /// هل يجري تحميل الإعدادات الآن؟
  bool get isLoading => _isLoading;

  /// آخر رسالة خطأ عربية (أو null).
  String? get errorMessage => _errorMessage;

  /// اسم أمين المخزن الحالي.
  String get warehouseKeeperName => _settings.warehouseKeeperName;

  /// هل يوجد توقيع افتراضي محفوظ؟
  bool get hasDefaultSignature =>
      _settings.defaultKeeperSignature?.isNotEmpty ?? false;

  /// تحميل الإعدادات من قاعدة البيانات.
  Future<void> loadSettings() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _settings = await _database.getAppSettings();
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// حفظ الإعدادات كاملة، ثم إعادة قراءتها من قاعدة البيانات.
  Future<bool> updateSettings(AppSettings updated) async {
    _errorMessage = null;
    try {
      final int rows = await _database.updateAppSettings(updated);
      if (rows == 0) {
        _errorMessage = 'تعذّر تحديث الإعدادات: صف الإعدادات غير موجود.';
        notifyListeners();
        return false;
      }
      _settings = await _database.getAppSettings();
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = describeDatabaseError(error);
      notifyListeners();
      return false;
    }
  }

  /// تحديث اسم أمين المخزن فقط (مع رفض الاسم الفارغ).
  Future<bool> updateKeeperName(String name) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'لا يمكن أن يكون اسم أمين المخزن فارغًا.';
      notifyListeners();
      return false;
    }
    return updateSettings(_settings.copyWith(warehouseKeeperName: trimmed));
  }

  /// حفظ أو مسح التوقيع الافتراضي.
  ///
  /// تمرير `null` صراحةً **يمسح** التوقيع المحفوظ (يُخزَّن NULL في قاعدة
  /// البيانات) — لأن `AppSettings.copyWith` يميّز بين «لم يُمرَّر» و«null».
  Future<bool> updateDefaultSignature(Uint8List? signatureBytes) async {
    return updateSettings(
      _settings.copyWith(defaultKeeperSignature: signatureBytes),
    );
  }

  /// مسح رسالة الخطأ الحالية.
  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }
}
