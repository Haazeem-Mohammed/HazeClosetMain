final List<Map<String, String>> countryList = [
  {'code': 'US', 'name': 'United States', 'currency': 'USD', 'symbol': '\$', 'flag': '🇺🇸'},
  {'code': 'GB', 'name': 'United Kingdom', 'currency': 'GBP', 'symbol': '£', 'flag': '🇬🇧'},
  {'code': 'IN', 'name': 'India', 'currency': 'INR', 'symbol': '₹', 'flag': '🇮🇳'},
  {'code': 'AE', 'name': 'United Arab Emirates', 'currency': 'AED', 'symbol': 'د.إ', 'flag': '🇦🇪'},
  {'code': 'LK', 'name': 'Sri Lanka', 'currency': 'LKR', 'symbol': 'LKR ', 'flag': '🇱🇰'},
  {'code': 'AU', 'name': 'Australia', 'currency': 'AUD', 'symbol': 'A\$', 'flag': '🇦🇺'},
  {'code': 'CA', 'name': 'Canada', 'currency': 'CAD', 'symbol': 'C\$', 'flag': '🇨🇦'},
  {'code': 'DE', 'name': 'Germany', 'currency': 'EUR', 'symbol': '€', 'flag': '🇩🇪'},
  {'code': 'FR', 'name': 'France', 'currency': 'EUR', 'symbol': '€', 'flag': '🇫🇷'},
  {'code': 'CN', 'name': 'China', 'currency': 'CNY', 'symbol': '¥', 'flag': '🇨🇳'},
  {'code': 'JP', 'name': 'Japan', 'currency': 'JPY', 'symbol': '¥', 'flag': '🇯🇵'},
  {'code': 'SA', 'name': 'Saudi Arabia', 'currency': 'SAR', 'symbol': 'ر.س', 'flag': '🇸🇦'},
  {'code': 'SG', 'name': 'Singapore', 'currency': 'SGD', 'symbol': 'S\$', 'flag': '🇸🇬'},
  {'code': 'MY', 'name': 'Malaysia', 'currency': 'MYR', 'symbol': 'RM', 'flag': '🇲🇾'},
];

Map<String, String> getCountryByCode(String code) {
  return countryList.firstWhere((c) => c['code'] == code, orElse: () => countryList[0]);
}
