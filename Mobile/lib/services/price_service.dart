import 'dart:convert';
import 'package:http/http.dart' as http;

class PriceService {
  static const String baseUrl = 'http://10.0.2.2:8080';

  static Future<Map<String, dynamic>> getPrices() async {
    final url = Uri.parse('$baseUrl/api/prices');

    final response = await http.get(url).timeout(
      const Duration(seconds: 15),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Failed to load prices: ${response.statusCode}');
  }
}