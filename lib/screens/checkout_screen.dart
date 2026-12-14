import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../config.dart';
import '../models/cart.dart';
import '../services/api_service.dart';

// Muestra el Checkout de Stripe dentro de un WebView.
class CheckoutScreen extends StatefulWidget {
  final String url;
  final String sessionId;
  final List<Map<String, dynamic>> items;

  const CheckoutScreen({
    super.key,
    required this.url,
    required this.sessionId,
    required this.items,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late final WebViewController _controller;
  bool _processing = false; // evita crear la orden dos veces

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final url = request.url;

            // Pago exitoso
            if (url.startsWith(successUrl)) {
              final sessionId =
                  Uri.parse(url).queryParameters['session_id'] ??
                      widget.sessionId;
              _onSuccess(sessionId);
              return NavigationDecision.prevent;
            }

            // Pago cancelado
            if (url.startsWith(cancelUrl)) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Pago cancelado')));
              Navigator.pop(context, false);
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  // POST /api/orders -> descuenta stock en PostgreSQL
  Future<void> _onSuccess(String sessionId) async {
    if (_processing) return;
    setState(() => _processing = true);
    try {
      // Si el session_id viene sin reemplazar ({CHECKOUT_SESSION_ID}) usamos el guardado
      final id = sessionId.startsWith('cs_') ? sessionId : widget.sessionId;
      await ApiService.createOrder(widget.items, id);
      Cart.clear();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pago con Stripe')),
      body: _processing
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Registrando tu orden...'),
                ],
              ),
            )
          : WebViewWidget(controller: _controller),
    );
  }
}
