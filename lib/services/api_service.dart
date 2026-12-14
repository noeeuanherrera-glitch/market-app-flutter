import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/product.dart';

// Todas las llamadas HTTP de la app.
class ApiService {
  // Headers con el token de Firebase del usuario actual.
  static Future<Map<String, String>> _headers() async {
    final token = await FirebaseAuth.instance.currentUser!.getIdToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  // GET /api/products
  static Future<List<Product>> getProducts() async {
    final res = await http.get(Uri.parse('$baseUrl/api/products'),
        headers: await _headers());
    if (res.statusCode != 200) {
      throw Exception('Error ${res.statusCode} al cargar productos');
    }
    final List data = jsonDecode(utf8.decode(res.bodyBytes));
    return data.map((e) => Product.fromJson(e)).toList();
  }

  // POST /api/products -> 201
  static Future<void> createProduct(Product p) async {
    final res = await http.post(Uri.parse('$baseUrl/api/products'),
        headers: await _headers(), body: jsonEncode(p.toJson()));
    if (res.statusCode != 201 && res.statusCode != 200) {
      throw Exception('Error ${res.statusCode} al crear producto');
    }
  }

  // PUT /api/products/{id} -> 200
  static Future<void> updateProduct(Product p) async {
    final res = await http.put(Uri.parse('$baseUrl/api/products/${p.id}'),
        headers: await _headers(), body: jsonEncode(p.toJson()));
    if (res.statusCode != 200) {
      throw Exception('Error ${res.statusCode} al actualizar producto');
    }
  }

  // DELETE /api/products/{id} -> 204
  static Future<void> deleteProduct(int id) async {
    final res = await http.delete(Uri.parse('$baseUrl/api/products/$id'),
        headers: await _headers());
    if (res.statusCode != 204 && res.statusCode != 200) {
      throw Exception('Error ${res.statusCode} al eliminar producto');
    }
  }

  // POST /api/payments/create-checkout-session -> {"url":..., "sessionId":...}
  static Future<Map<String, dynamic>> createCheckoutSession(
      List<Map<String, dynamic>> items) async {
    final res = await http.post(
        Uri.parse('$baseUrl/api/payments/create-checkout-session'),
        headers: await _headers(),
        body: jsonEncode({'items': items}));
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Error ${res.statusCode} al crear sesión de pago');
    }
    return jsonDecode(res.body);
  }

  // POST /api/orders -> 201 (400 si no hay stock)
  static Future<void> createOrder(
      List<Map<String, dynamic>> items, String stripeSessionId) async {
    final res = await http.post(Uri.parse('$baseUrl/api/orders'),
        headers: await _headers(),
        body: jsonEncode({'items': items, 'stripeSessionId': stripeSessionId}));
    if (res.statusCode == 400) {
      throw Exception('Stock insuficiente: ${res.body}');
    }
    if (res.statusCode != 201 && res.statusCode != 200) {
      throw Exception('Error ${res.statusCode} al crear la orden');
    }
  }

  // Sube la imagen a Supabase Storage y regresa la URL pública.
  static Future<String> uploadImage(Uint8List bytes) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final uploadUrl =
        '$supabaseUrl/storage/v1/object/$supabaseBucket/$fileName';

    final res = await http.post(
      Uri.parse(uploadUrl),
      headers: {
        'apikey': supabaseAnonKey,
        'Authorization': 'Bearer $supabaseAnonKey',
        'x-upsert': 'true',
        'Content-Type': 'image/jpeg',
      },
      body: bytes,
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Error ${res.statusCode} al subir imagen: ${res.body}');
    }
    return '$supabaseUrl/storage/v1/object/public/$supabaseBucket/$fileName';
  }
}
