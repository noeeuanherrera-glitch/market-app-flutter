import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../services/api_service.dart';

// Formulario para crear (product == null) o editar un producto.
class ProductFormScreen extends StatefulWidget {
  final Product? product;
  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  String _imageUrl = '';
  bool _uploading = false;
  bool _saving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    if (p != null) {
      _nameCtrl.text = p.name;
      _descCtrl.text = p.description;
      _priceCtrl.text = p.price.toString();
      _stockCtrl.text = p.stock.toString();
      _imageUrl = p.imageUrl;
    }
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // Elige foto (galería o cámara) y la sube a Supabase.
  Future<void> _pickImage(ImageSource source) async {
    final XFile? photo = await ImagePicker()
        .pickImage(source: source, imageQuality: 70, maxWidth: 1024);
    if (photo == null) return; // el usuario canceló

    setState(() => _uploading = true);
    try {
      final bytes = await photo.readAsBytes();
      final url = await ApiService.uploadImage(bytes);
      setState(() => _imageUrl = url); // URL pública guardada en imageUrl
      _showMessage('Imagen subida');
    } catch (e) {
      _showMessage('$e');
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _save() async {
    final price = double.tryParse(_priceCtrl.text);
    final stock = int.tryParse(_stockCtrl.text);
    if (_nameCtrl.text.trim().isEmpty || price == null || stock == null) {
      _showMessage('Completa nombre, precio y stock válidos');
      return;
    }

    final product = Product(
      id: widget.product?.id,
      name: _nameCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      price: price,
      stock: stock,
      imageUrl: _imageUrl,
    );

    setState(() => _saving = true);
    try {
      if (_isEditing) {
        await ApiService.updateProduct(product);
      } else {
        await ApiService.createProduct(product);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _showMessage('$e');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: Text(_isEditing ? 'Editar producto' : 'Nuevo producto')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Vista previa de la imagen
          Center(
            child: _uploading
                ? const SizedBox(
                    height: 160,
                    child: Center(child: CircularProgressIndicator()))
                : _imageUrl.isEmpty
                    ? const Icon(Icons.image, size: 160, color: Colors.grey)
                    : Image.network(_imageUrl,
                        height: 160,
                        errorBuilder: (context, error, stack) =>
                            const Icon(Icons.broken_image, size: 160)),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed:
                    _uploading ? null : () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galería'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed:
                    _uploading ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Cámara'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Nombre')),
          TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(labelText: 'Descripción')),
          TextField(
              controller: _priceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Precio (MXN)')),
          TextField(
              controller: _stockCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Stock')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: (_saving || _uploading) ? null : _save,
            child: Text(_saving ? 'Guardando...' : 'Guardar'),
          ),
        ],
      ),
    );
  }
}
