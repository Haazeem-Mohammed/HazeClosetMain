import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyService {
  Future<Map<String, dynamic>> detectCountryAndCurrency() async {
    try {
      final response = await http.get(Uri.parse('http://ip-api.com/json/')).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
         final data = jsonDecode(response.body);
         if (data['status'] == 'success') {
            return {
               'countryName': data['country'],
               'countryCode': data['countryCode'],
            };
         }
      }
    } catch (_) {}
    return {'countryName': 'United States', 'countryCode': 'US'}; // Fallback
  }

  Future<Map<String, dynamic>> getExchangeRates() async {
    try {
      final response = await http.get(Uri.parse('https://open.er-api.com/v6/latest/USD')).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['result'] == 'success') {
          return data['rates'] as Map<String, dynamic>;
        }
      }
    } catch (_) {}
    return {'USD': 1.0}; // Fallback
  }
}
