import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/currency_service.dart';
import '../core/constants/country_data.dart';

class CurrencyViewModel extends ChangeNotifier {
  final SharedPreferences _prefs;
  final CurrencyService _service = CurrencyService();

  late Map<String, String> _selectedCountry;
  Map<String, dynamic> _rates = {'USD': 1.0};
  bool _isLoading = false;

  CurrencyViewModel(this._prefs) {
    // Default synchronous initialization to avoid latency if already saved
    final savedCode = _prefs.getString('countryCode');
    if (savedCode != null) {
      _selectedCountry = getCountryByCode(savedCode);
    } else {
      _selectedCountry = countryList[0];
    }
    _init();
  }

  bool get isLoading => _isLoading;
  Map<String, String> get selectedCountry => _selectedCountry;

  // Called to check if we've officially selected or auto-detected country recently
  bool get hasSelectedCountry => _prefs.getBool('hasSelectedCountry') ?? false;

  Future<void> _init() async {
    _isLoading = true;
    notifyListeners();

    _loadCachedRates(); // Load immediately

    try {
      final newRates = await _service.getExchangeRates();
      if (newRates.length > 1) {
        _rates = newRates;
        _prefs.setString('cachedRates', jsonEncode(_rates));
      }
    } catch (_) {
      // Keep cached
    }

    if (!hasSelectedCountry) {
      final detected = await _service.detectCountryAndCurrency();
      _selectedCountry = getCountryByCode(detected['countryCode']!);
      // We don't mark 'hasSelectedCountry' true yet, let the WelcomeScreen do that.
    }

    _isLoading = false;
    notifyListeners();
  }

  void setCountry(Map<String, String> country) {
    _selectedCountry = country;
    _prefs.setString('countryCode', country['code']!);
    _prefs.setString('currencyCode', country['currency']!);
    _prefs.setBool('hasSelectedCountry', true);
    notifyListeners();
  }

  void confirmSelection() {
    _prefs.setString('countryCode', _selectedCountry['code']!);
    _prefs.setString('currencyCode', _selectedCountry['currency']!);
    _prefs.setBool('hasSelectedCountry', true);
    notifyListeners();
  }

  void _loadCachedRates() {
    final cached = _prefs.getString('cachedRates');
    if (cached != null) {
      try {
        _rates = jsonDecode(cached) as Map<String, dynamic>;
      } catch (_) {}
    }
  }

  double getExchangeRate() {
    final currency = _selectedCountry['currency'] ?? 'USD';
    final rate = _rates[currency];
    if (rate is int) return rate.toDouble();
    if (rate is double) return rate;
    return 1.0;
  }

  String formatPrice(double basePrice) {
    final rate = getExchangeRate();
    final convertedPrice = basePrice * rate;
    final symbol = _selectedCountry['symbol'] ?? '\$';
    
    // For large numbers, drop decimals
    if (convertedPrice > 1000) {
      return '$symbol${convertedPrice.toStringAsFixed(0).replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), ",")}';
    } else {
      return '$symbol${convertedPrice.toStringAsFixed(2)}';
    }
  }
}
