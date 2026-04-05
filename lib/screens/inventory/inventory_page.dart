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
  final _searchController = TextEditingController();
  final _service = ProductService();
  String _selectedCategory = 'Tat ca';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProductModel>>(
      stream: _service.streamProducts(),
      builder: (context, snapshot) {
        final products = snapshot.data ?? const [];
        final categories = _buildCategories(products);
        final query = _searchController.text.trim().toLowerCase();

        final filtered = products.where((product) {
          final matchesCategory = _selectedCategory == 'Tat ca'
              ? true
              : product.loaisp.toLowerCase() == _selectedCategory.toLowerCase();
          final matchesQuery = query.isEmpty ||
              product.tensp.toLowerCase().contains(query) ||
              product.idsanpham.toLowerCase().contains(query) ||
              product.loaisp.toLowerCase().contains(query);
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
                hintText: 'Tìm kiếm sản phầm....',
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
                itemBuilder: (_, index) {
                  final category = categories[index];
                  final selected = category == _selectedCategory;
                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _selectedCategory = category);
                    },
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemCount: categories.length,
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
                        'Hãy bấm nút + để thêm sản phầm ',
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

  List<String> _buildCategories(List<ProductModel> products) {
    final set = <String>{'Tất cả'};
    for (final product in products) {
      if (product.loaisp.trim().isNotEmpty) {
        set.add(product.loaisp);
      }
    }
    return set.toList();
  }

  Future<void> _confirmDelete(ProductModel product) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Xóa sản phầm'),
          content: Text('Bạn có chắc chắn muốn xóa sản phầm này ${product.tensp}?'),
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
        const SnackBar(content: Text('Đã xóa sản phầm')),
      );
    }
  }
}
