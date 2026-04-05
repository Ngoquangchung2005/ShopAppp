import 'package:flutter/material.dart';

import '../../models/product_model.dart';
import '../../services/ai_service.dart';
import '../../services/image_base64_service.dart';
import '../../services/product_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/smart_product_image.dart';

class ProductFormPage extends StatefulWidget {
  final ProductModel? product;

  const ProductFormPage({super.key, this.product});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _productService = ProductService();
  final _imageService = ImageBase64Service();
  final _aiService = AiService();

  late final TextEditingController _idController;
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _priceController;

  String _imageValue = '';
  bool _saving = false;

  bool get isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _idController = TextEditingController(
      text: product?.idsanpham ?? _generateProductId(),
    );
    _nameController = TextEditingController(text: product?.tensp ?? '');
    _categoryController = TextEditingController(text: product?.loaisp ?? '');
    _priceController = TextEditingController(
      text: product == null ? '' : product.gia.toStringAsFixed(0),
    );
    _imageValue = product?.hinhanh ?? '';
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  String _generateProductId() {
    final time = DateTime.now().millisecondsSinceEpoch.toString();
    return 'SP-${time.substring(time.length - 6)}';
  }

  Future<void> _pickImage() async {
    final image = await _imageService.pickFromGalleryAsBase64();
    if (image != null) {
      setState(() => _imageValue = image);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final product = ProductModel(
      idsanpham: _idController.text.trim(),
      tensp: _nameController.text.trim(),
      loaisp: _categoryController.text.trim(),
      gia: double.tryParse(_priceController.text.trim()) ?? 0,
      hinhanh: _imageValue,
    );

    setState(() => _saving = true);

    try {
      if (!isEditing) {
        final exists = await _productService.existsProduct(product.idsanpham);
        if (exists) {
          _showSnack('ID sản phẩm đã tồn tại. Hãy đổi ID khác.');
          return;
        }
      }

      await _productService.saveProduct(product);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(isEditing ? 'Đã cập nhật sản phẩm' : 'Đã thêm sản phầm'),
        ),
      );
    } catch (_) {
      _showSnack('Không lưu được sản phầm.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (!isEditing) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa sản phẩm'),
        content: const Text('Hành động không thể hoàn tác.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _productService.deleteProduct(_idController.text.trim());
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã xóa sản phẩm')),
      );
    }
  }
  Future<void> _askAi() async {
    final promptController = TextEditingController();

    final prompt = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AI gợi ý sản phẩm'),
        content: TextField(
          controller: promptController,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Ví dụ : Giày chạy bộ sinh viên, gia tầm 1 triệu',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, promptController.text.trim()),
            child: const Text('Gợi ý'),
          ),
        ],
      ),
    );

    if (prompt == null || prompt.isEmpty) return;

    try {
      final result = await _aiService.suggestProduct(prompt);

      debugPrint('AI result: $result');

      final tensp = (result['tensp'] ?? '').toString().trim();
      final loaisp = (result['loaisp'] ?? '').toString().trim();
      final gia = result['gia'];

      if (!mounted) return;

      if (tensp.isEmpty && loaisp.isEmpty && gia == null) {
        _showSnack('AI co tra ve, nhung khong tach duoc du lieu.');
        return;
      }

      setState(() {
        if (tensp.isNotEmpty) {
          _nameController.text = tensp;
        }
        if (loaisp.isNotEmpty) {
          _categoryController.text = loaisp;
        }
        if (gia != null) {
          _priceController.text = gia.toString().replaceAll('.0', '');
        }
      });

      _showSnack('AI da dien goi y vao form.');
    } catch (e) {
      debugPrint('AI error: $e');
      _showSnack('Loi AI local: $e');
    }
  }
  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Cập nhật sản phẩm' : 'Thêm sản phẩm'),
        actions: [
          IconButton(
            onPressed: _askAi,
            icon: const Icon(Icons.auto_awesome_outlined),
            tooltip: 'AI gợi ý',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Hình ảnh sản phẩm',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.softPurple,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'BẮT BUỘC',
                              style: TextStyle(
                                color: AppTheme.primaryPurple,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _pickImage,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                height: 160,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF6F7FD),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFCED3E4),
                                    style: BorderStyle.solid,
                                  ),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.upload_rounded, size: 32),
                                    SizedBox(height: 8),
                                    Text('Chọn ảnh'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Stack(
                              children: [
                                Container(
                                  height: 160,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: SmartProductImage(
                                    value: _imageValue,
                                    width: double.infinity,
                                    height: 160,
                                    radius: 20,
                                  ),
                                ),
                                if (_imageValue.isNotEmpty)
                                  Positioned(
                                    top: 10,
                                    right: 10,
                                    child: CircleAvatar(
                                      backgroundColor: Colors.white,
                                      child: IconButton(
                                        onPressed: () {
                                          setState(() => _imageValue = '');
                                        },
                                        icon: const Icon(Icons.close, color: Colors.red),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _idController,
                        enabled: !isEditing,
                        decoration: const InputDecoration(
                          labelText: 'ID sản phẩm',
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) return 'Nhập ID sản phẩm';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Tên sản phẩm',
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) return 'Nhập tên sản phẩm';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _categoryController,
                              decoration: const InputDecoration(
                                labelText: 'Loại sản phẩm',
                                hintText: 'Dien tu / Gia dung / Phu kien / Giay dep',
                              ),
                              validator: (value) {
                                if ((value ?? '').trim().isEmpty) {
                                  return 'Nhap loai san pham';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Giá bán (VND)',
                              ),
                              validator: (value) {
                                final price = double.tryParse((value ?? '').trim());
                                if (price == null) return 'Nhap gia hop le';
                                if (price < 0) return 'Gia phai lon hon 0';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.softBlue,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFD8E4FF)),
                        ),
                        child: const Text(
                          'Thông tin sẵn sàng để lưu lại.',
                          style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isEditing) ...[
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Xóa sản phẩm',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text('Hành động không thể hoàn tác.'),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: _delete,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.softRed,
                            foregroundColor: Colors.redAccent,
                          ),
                          child: const Text('Xoa'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text('Cập nhật'),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: GradientButton(
                      text: _saving ? 'Dang luu...' : 'Luu san pham',
                      icon: Icons.save_outlined,
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
