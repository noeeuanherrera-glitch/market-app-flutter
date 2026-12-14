import 'package:flutter/material.dart';

import '../models/cart.dart';
import '../services/api_service.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _loading = false;

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _increase(CartItem item) {
    // Validación de stock
    if (item.quantity + 1 > item.product.stock) {
      _showMessage('Solo hay ${item.product.stock} en stock');
      return;
    }
    setState(() => item.quantity++);
  }

  void _decrease(CartItem item) {
    setState(() {
      item.quantity--;
      if (item.quantity <= 0) Cart.items.remove(item);
    });
  }

  void _remove(CartItem item) {
    setState(() => Cart.items.remove(item));
  }

  // 1) Pide al backend la sesión de Stripe  2) Abre el WebView
  Future<void> _pay() async {
    setState(() => _loading = true);
    try {
      final items = Cart.toItemsJson();
      final session = await ApiService.createCheckoutSession(items);
      if (!mounted) return;

      final paid = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CheckoutScreen(
            url: session['url'],
            sessionId: session['sessionId'],
            items: items,
          ),
        ),
      );

      if (paid == true) {
        if (mounted) Navigator.pop(context, true); // regresa al catálogo
        return;
      }
    } catch (e) {
      _showMessage('$e');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Carrito')),
      body: Cart.items.isEmpty
          ? const Center(child: Text('El carrito está vacío'))
          : ListView.builder(
              itemCount: Cart.items.length,
              itemBuilder: (context, index) {
                final item = Cart.items[index];
                return ListTile(
                  title: Text(item.product.name),
                  subtitle: Text(
                      '\$${item.product.price.toStringAsFixed(2)} x ${item.quantity} = '
                      '\$${(item.product.price * item.quantity).toStringAsFixed(2)} MXN'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: () => _decrease(item)),
                      Text('${item.quantity}'),
                      IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () => _increase(item)),
                      IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _remove(item)),
                    ],
                  ),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total: \$${Cart.total().toStringAsFixed(2)} MXN',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (Cart.items.isEmpty || _loading) ? null : _pay,
                  icon: const Icon(Icons.payment),
                  label: Text(_loading ? 'Cargando...' : 'Pagar con Stripe'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
