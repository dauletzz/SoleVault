import 'dart:convert';
import 'package:http/http.dart' as http;
import 'product.dart';

class CloudCatalog {
  static final endpoint = Uri.https(
    'dummyjson.com',
    '/products/category/mens-shoes',
  );
  final http.Client client;
  CloudCatalog(this.client);
  Future<List<Product>> fetch() async {
    final response = await client
        .get(endpoint, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', endpoint);
    }
    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final products = (body['products'] as List)
        .cast<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
    if (products.isEmpty ||
        products.map((p) => p.id).toSet().length != products.length) {
      throw const FormatException('Invalid collection');
    }
    for (final product in products) {
      product.toSneaker();
    }
    return products;
  }
}
