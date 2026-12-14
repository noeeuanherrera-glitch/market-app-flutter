import 'product.dart';

// Un renglón del carrito: producto + cantidad.
class CartItem {
  final Product product;
  int quantity;

  CartItem(this.product, this.quantity);
}

// Carrito global sencillo (una lista estática compartida por las pantallas).
class Cart {
  static final List<CartItem> items = [];

  // Intenta agregar 1 unidad. Regresa false si se supera el stock.
  static bool add(Product product) {
    for (final item in items) {
      if (item.product.id == product.id) {
        if (item.quantity + 1 > product.stock) return false;
        item.quantity++;
        return true;
      }
    }
    if (product.stock < 1) return false;
    items.add(CartItem(product, 1));
    return true;
  }

  static double total() {
    double sum = 0;
    for (final item in items) {
      sum += item.product.price * item.quantity;
    }
    return sum;
  }

  // Formato que pide el backend: [{"productId":1,"quantity":2}]
  static List<Map<String, dynamic>> toItemsJson() {
    return items
        .map((i) => {'productId': i.product.id, 'quantity': i.quantity})
        .toList();
  }

  static void clear() => items.clear();
}
