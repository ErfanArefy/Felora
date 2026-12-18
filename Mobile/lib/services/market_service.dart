import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MarketService {
  static const String baseUrl = 'https://nerkhara.com/api/v1';

  static const List<String> assets = [
    'gold-18k',
    'usd',
    'btc',
    'usdt',
  ];

  static Future<Map<String, dynamic>> getLatestPrice(String asset) async {
    if (!assets.contains(asset)) {
      throw Exception('دارایی نامعتبر است.');
    }

    final url = Uri.parse('$baseUrl/latest/$asset.json');

    final response = await http.get(
      url,
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('دریافت قیمت با خطا مواجه شد.');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map || decoded['item'] is! Map) {
      throw Exception('ساختار اطلاعات دریافتی معتبر نیست.');
    }

    return Map<String, dynamic>.from(decoded['item']);
  }

  static Future<void> saveCachedPrice(
      String asset,
      Map<String, dynamic> item,
      ) async {
    if (!assets.contains(asset)) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'cached_price_$asset',
        jsonEncode(item),
      );
      await prefs.setString(
        'cached_price_time_$asset',
        DateTime.now().toIso8601String(),
      );
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> getCachedPrice(
      String asset,
      ) async {
    if (!assets.contains(asset)) return null;

    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('cached_price_$asset');

      if (cached == null) return null;

      final decoded = jsonDecode(cached);

      if (decoded is! Map) return null;

      final item = Map<String, dynamic>.from(decoded);
      item['stale'] = true;
      item['_cached_at'] =
          prefs.getString('cached_price_time_$asset');

      return item;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> getHistory(String asset) async {
    if (!assets.contains(asset)) {
      throw Exception('دارایی نامعتبر است.');
    }

    final url = Uri.parse('$baseUrl/history/$asset.json');

    final response = await http.get(
      url,
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('دریافت تاریخچه با خطا مواجه شد.');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map || decoded['points'] is! List) {
      throw Exception('ساختار تاریخچه معتبر نیست.');
    }

    return Map<String, dynamic>.from(decoded);
  }
}