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
  bool _aiLoading = false;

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

  String _normalizeText(String value) {
    return value.trim().toLowerCase();
  }

  List<String> _buildExistingCategories(List<ProductModel> products) {
    final categories = <String>{};

    for (final product in products) {
      final category = product.loaisp.trim();
      if (category.isNotEmpty) {
        categories.add(category);
      }
    }

    final result = categories.toList();
    result.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return result;
  }

  Future<void> _pickImage() async {
    final image = await _imageService.pickFromGalleryAsBase64();
    if (image != null) {
      setState(() => _imageValue = image);
    }
  }

  Future<void> _askAi() async {
    if (_imageValue.trim().isEmpty) {
      _showSnack('Bạn hãy chọn ảnh sản phẩm trước.');
      return;
    }

    setState(() => _aiLoading = true);

    try {
      final result = await _aiService.suggestProductFromImage(_imageValue);

      if (!mounted) return;

      if (result == null) {
        _showSnack('AI không đọc được ảnh sản phẩm.');
        return;
      }

      if (result['error'] == 'RATE_LIMIT') {
        _showSnack((result['message'] ?? 'AI đang quá tải.').toString());
        return;
      }

      final idsanpham = (result['idsanpham'] ?? '').toString().trim();
      final tensp = (result['tensp'] ?? '').toString().trim();
      final loaisp = (result['loaisp'] ?? '').toString().trim();
      final gia = (result['gia'] ?? '').toString().trim();

      if (idsanpham.isEmpty &&
          tensp.isEmpty &&
          loaisp.isEmpty &&
          gia.isEmpty) {
        _showSnack('AI có trả về nhưng dữ liệu chưa đủ để áp dụng.');
        return;
      }

      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Xác nhận dữ liệu AI từ ảnh'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ID sản phẩm: ${idsanpham.isEmpty ? "(không có)" : idsanpham}',
              ),
              const SizedBox(height: 8),
              Text(
                'Tên sản phẩm: ${tensp.isEmpty ? "(không có)" : tensp}',
              ),
              const SizedBox(height: 8),
              Text(
                'Loại sản phẩm: ${loaisp.isEmpty ? "(không có)" : loaisp}',
              ),
              const SizedBox(height: 8),
              Text(
                'Giá bán: ${gia.isEmpty ? "(không có)" : gia}',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Bỏ qua'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Áp dụng'),
            ),
          ],
        ),
      );

      if (accepted != true) return;

      setState(() {
        if (!isEditing && idsanpham.isNotEmpty) {
          _idController.text = idsanpham;
        }
        if (tensp.isNotEmpty) {
          _nameController.text = tensp;
        }
        if (loaisp.isNotEmpty) {
          _categoryController.text = loaisp;
        }
        if (gia.isNotEmpty) {
          _priceController.text = gia;
        }
      });

      _showSnack('Đã áp dụng dữ liệu AI từ ảnh vào form.');
    } catch (e) {
      debugPrint('AI image error: $e');
      _showSnack('Lỗi AI từ ảnh: $e');
    } finally {
      if (mounted) {
        setState(() => _aiLoading = false);
      }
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
          content: Text(
            isEditing ? 'Đã cập nhật sản phẩm' : 'Đã thêm sản phẩm',
          ),
        ),
      );
    } catch (_) {
      _showSnack('Không lưu được sản phẩm.');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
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

  void _showSnack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildCategoryField(List<String> existingCategories) {
    final keyword = _normalizeText(_categoryController.text);

    final matchedCategories = existingCategories.where((category) {
      if (keyword.isEmpty) return true;
      return _normalizeText(category).contains(keyword);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _categoryController,
          decoration: const InputDecoration(
            labelText: 'Loại sản phẩm',
            hintText: 'Nhập loại mới hoặc chọn loại có sẵn',
          ),
          onChanged: (_) => setState(() {}),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) {
              return 'Nhập loại sản phẩm';
            }
            return null;
          },
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Loại đã có',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (matchedCategories.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.softBlue,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD8E4FF)),
            ),
            child: const Text(
              'Chưa có loại phù hợp. Bạn vẫn có thể nhập loại mới.',
              style: TextStyle(color: AppTheme.primaryBlue),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: matchedCategories.map((category) {
              final selected =
                  _normalizeText(category) == _normalizeText(_categoryController.text);

              return ChoiceChip(
                label: Text(category),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _categoryController.text = category;
                    _categoryController.selection = TextSelection.fromPosition(
                      TextPosition(offset: _categoryController.text.length),
                    );
                  });
                },
              );
            }).toList(),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProductModel>>(
      stream: _productService.streamProducts(),
      builder: (context, snapshot) {
        final products = snapshot.data ?? const <ProductModel>[];
        final existingCategories = _buildExistingCategories(products);

        return Scaffold(
          appBar: AppBar(
            title: Text(isEditing ? 'Cập nhật sản phẩm' : 'Thêm sản phẩm'),
            actions: [
              IconButton(
                onPressed: _aiLoading ? null : _askAi,
                icon: _aiLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.auto_awesome_outlined),
                tooltip: _aiLoading ? 'AI đang quét ảnh...' : 'AI quét từ ảnh',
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
                                    SizedBox(
                                      height: 160,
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
                                            icon: const Icon(
                                              Icons.close,
                                              color: Colors.red,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _aiLoading ? null : _askAi,
                              icon: _aiLoading
                                  ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Icon(Icons.auto_awesome),
                              label: Text(
                                _aiLoading
                                    ? 'Đang quét ảnh bằng AI...'
                                    : 'Quét ảnh bằng AI',
                              ),
                            ),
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
                              if ((value ?? '').trim().isEmpty) {
                                return 'Nhập ID sản phẩm';
                              }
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
                              if ((value ?? '').trim().isEmpty) {
                                return 'Nhập tên sản phẩm';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildCategoryField(existingCategories),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _priceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Giá bán (VND)',
                            ),
                            validator: (value) {
                              final price = double.tryParse((value ?? '').trim());
                              if (price == null) return 'Nhập giá hợp lệ';
                              if (price < 0) return 'Giá phải lớn hơn 0';
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.softBlue,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFD8E4FF),
                              ),
                            ),
                            child: const Text(
                              'Bạn có thể nhập loại mới hoặc bấm chọn loại đã có.',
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
                              child: const Text('Xóa'),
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
                          child: const Text('Hủy'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 2,
                        child: GradientButton(
                          text: _saving ? 'Đang lưu...' : 'Lưu sản phẩm',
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
      },
    );
  }
}