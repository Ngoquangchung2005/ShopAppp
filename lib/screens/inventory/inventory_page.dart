import 'package:flutter/material.dart';

import '../../models/product_model.dart';
import '../../services/product_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/product_card.dart';
import 'product_form_page.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  static const String _allCategoryLabel = 'Tất cả';

  final TextEditingController _searchController = TextEditingController();
  final ProductService _service = ProductService();

  String _selectedCategory = _allCategoryLabel;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalizeText(String value) {
    return value.trim().toLowerCase();
  }

  List<String> _buildCategories(List<ProductModel> products) {
    final categories = <String>{_allCategoryLabel};

    for (final product in products) {
      final category = product.loaisp.trim();
      if (category.isNotEmpty) {
        categories.add(category);
      }
    }

    final result = categories.toList();
    result.sort((a, b) {
      if (a == _allCategoryLabel) return -1;
      if (b == _allCategoryLabel) return 1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProductModel>>(
      stream: _service.streamProducts(),
      builder: (context, snapshot) {
        final products = snapshot.data ?? const <ProductModel>[];
        final categories = _buildCategories(products);

        final effectiveSelectedCategory = categories.contains(_selectedCategory)
            ? _selectedCategory
            : _allCategoryLabel;

        final query = _normalizeText(_searchController.text);

        final filtered = products.where((product) {
          final matchesCategory = effectiveSelectedCategory == _allCategoryLabel
              ? true
              : _normalizeText(product.loaisp) ==
              _normalizeText(effectiveSelectedCategory);

          final matchesQuery = query.isEmpty ||
              _normalizeText(product.tensp).contains(query) ||
              _normalizeText(product.idsanpham).contains(query) ||
              _normalizeText(product.loaisp).contains(query);

          return matchesCategory && matchesQuery;
        }).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
          children: [
            const Text(
              'Kho hàng',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Quản lý danh sách sản phẩm hiện có',
              style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tìm kiếm sản phẩm...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, index) {
                  final category = categories[index];
                  final selected = category == effectiveSelectedCategory;

                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: const [
                      Icon(Icons.inventory_outlined, size: 60),
                      SizedBox(height: 12),
                      Text(
                        'Chưa có sản phẩm phù hợp',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Hãy bấm nút + để thêm sản phẩm',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...filtered.map(
                    (product) => ProductCard(
                  product: product,
                  onEdit: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductFormPage(product: product),
                      ),
                    );
                  },
                  onDelete: () => _confirmDelete(product),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDelete(ProductModel product) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Xóa sản phẩm'),
          content: Text(
            'Bạn có chắc chắn muốn xóa sản phẩm "${product.tensp}"?',
          ),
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
        );
      },
    );

    if (accepted == true) {
      await _service.deleteProduct(product.idsanpham);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xóa sản phẩm')),
      );
    }
  }
}