import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/cart.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import 'cart_screen.dart';
import 'product_form_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  // GET /api/products
  Future<void> _loadProducts() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.getProducts();
      setState(() => _products = list);
    } catch (e) {
      _showMessage('$e');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _addToCart(Product p) {
    final ok = Cart.add(p);
    setState(() {});
    _showMessage(ok
        ? '${p.name} agregado al carrito'
        : 'No hay más stock disponible de ${p.name}');
  }

  // Abre el formulario (product == null => crear)
  Future<void> _openForm([Product? product]) async {
    final saved = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
    if (saved == true) _loadProducts();
  }

  Future<void> _delete(Product p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Eliminar "${p.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ApiService.deleteProduct(p.id!);
      Cart.items.removeWhere((i) => i.product.id == p.id);
      _showMessage('Producto eliminado');
      _loadProducts();
    } catch (e) {
      _showMessage('$e');
    }
  }

  // Abre el carrito. Si regresa true, la compra fue exitosa.
  Future<void> _openCart() async {
    final paid = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
    setState(() {}); // actualiza el contador del carrito
    if (paid == true) {
      await _loadProducts(); // stock actualizado desde el backend
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('¡Compra exitosa!'),
          content: const Text('Tu orden fue registrada correctamente.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK')),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    int cartCount = 0;
    for (final i in Cart.items) {
      cartCount += i.quantity;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: [
          IconButton(
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_cart),
            ),
            onPressed: _openCart,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () {
              Cart.clear();
              FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProducts,
              child: _products.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 200),
                      Center(child: Text('No hay productos')),
                    ])
                  : ListView.builder(
                      itemCount: _products.length,
                      itemBuilder: (context, index) =>
                          _buildProductCard(_products[index]),
                    ),
            ),
    );
  }

  Widget _buildProductCard(Product p) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                p.imageUrl,
                width: 90,
                height: 90,
                fit: BoxFit.cover,
                // Ícono de respaldo si la imagen falla
                errorBuilder: (context, error, stack) => const SizedBox(
                  width: 90,
                  height: 90,
                  child: Icon(Icons.image_not_supported, size: 40),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(p.description),
                  Text('\$${p.price.toStringAsFixed(2)} MXN',
                      style: const TextStyle(color: Colors.green)),
                  Text('Stock: ${p.stock}'),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              p.stock > 0 ? () => _addToCart(p) : null,
                          icon: const Icon(Icons.add_shopping_cart, size: 18),
                          label: const Text('Agregar al carrito'),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: 'Editar',
                        onPressed: () => _openForm(p),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        tooltip: 'Eliminar',
                        onPressed: () => _delete(p),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
