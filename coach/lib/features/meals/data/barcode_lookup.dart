import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/coach_meal.dart';

/// Looks one product up by its barcode on Open Food Facts.
///
/// Only the barcode the coach scanned is asked for, and only the fields the
/// meal needs come back. Nothing is stored here; the coach decides what to keep.
/// Open Food Facts data is ODbL 1.0, credited in the app's data credits.
abstract class BarcodeLookup {
  Future<BarcodeProduct?> byBarcode(String barcode);
}

class OpenFoodFactsLookup implements BarcodeLookup {
  OpenFoodFactsLookup({http.Client? client, this.timeout = const Duration(seconds: 12)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const String _fields =
      'product_name,product_name_ar,brands,image_front_small_url,nutriments';

  @override
  Future<BarcodeProduct?> byBarcode(String barcode) async {
    final code = barcode.trim();
    if (code.isEmpty) return null;
    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$code.json',
      {'fields': _fields},
    );
    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode != 200) {
      throw StateError('barcode lookup failed with ${response.statusCode}');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if ((body['status'] as num?)?.toInt() != 1) return null;
    final product = body['product'] as Map<String, dynamic>?;
    if (product == null) return null;

    final name = _text(product['product_name_ar']) ?? _text(product['product_name']);
    if (name == null) return null;
    final nutriments = (product['nutriments'] as Map<String, dynamic>?) ?? const {};

    return BarcodeProduct(
      barcode: code,
      name: name,
      brand: _text(product['brands']),
      kcalPer100g: _number(nutriments['energy-kcal_100g']),
      proteinPer100g: _number(nutriments['proteins_100g']),
      carbsPer100g: _number(nutriments['carbohydrates_100g']),
      fatPer100g: _number(nutriments['fat_100g']),
      imageUrl: _text(product['image_front_small_url']),
    );
  }

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  static double? _number(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
