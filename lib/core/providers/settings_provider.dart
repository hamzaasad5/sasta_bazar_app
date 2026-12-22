import '../models/settings_model.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';

class SettingsProvider extends SafeChangeNotifier {
  SettingsModel? _settings;
  bool _isLoading = false;
  String? _error;

  SettingsModel? get settings => _settings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Default values
  double get shippingFee => _settings?.shippingFee ?? 10.0;
  double get taxRate => _settings?.taxRate ?? 0.1;
  String get currency => _settings?.currency ?? 'PKR';

  SettingsProvider() {
    loadSettings();
  }

  Future<void> loadSettings() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await FirebaseService.settingsCollection
          .doc('app_settings')
          .get()
          .timeout(dataReadTimeout);

      if (snapshot.exists) {
        _settings = SettingsModel.fromFirestore(snapshot);
      } else {
        _settings = null;
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = dataErrorMessage(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createDefaultSettings() async {
    try {
      final defaultSettings = SettingsModel(
        id: 'app_settings',
        shippingFee: 10.0,
        taxRate: 0.1,
        currency: 'PKR',
        updatedAt: DateTime.now(),
      );

      await FirebaseService.settingsCollection
          .doc('app_settings')
          .set(defaultSettings.toMap());

      _settings = defaultSettings;
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
    }
  }

  Future<bool> updateSettings({
    double? shippingFee,
    double? taxRate,
    String? currency,
  }) async {
    try {
      final updatedSettings = _settings?.copyWith(
            shippingFee: shippingFee,
            taxRate: taxRate,
            currency: currency,
            updatedAt: DateTime.now(),
          ) ??
          SettingsModel(
            id: 'app_settings',
            shippingFee: shippingFee ?? 10.0,
            taxRate: taxRate ?? 0.1,
            currency: currency ?? 'PKR',
            updatedAt: DateTime.now(),
          );

      await FirebaseService.settingsCollection
          .doc('app_settings')
          .update(updatedSettings.toMap());

      _settings = updatedSettings;
      notifyListeners();
      return true;
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateShippingFee(double shippingFee) async {
    return await updateSettings(shippingFee: shippingFee);
  }

  Future<bool> updateTaxRate(double taxRate) async {
    return await updateSettings(taxRate: taxRate);
  }
}
