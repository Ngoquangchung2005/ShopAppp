import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product_model.dart';

class ProductService {
  final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('sanpham');

  Stream<List<ProductModel>> streamProducts() {
    return _collection.snapshots().map((snapshot) {
      final products = snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data()))
          .toList();

      products.sort((a, b) => a.tensp.toLowerCase().compareTo(b.tensp.toLowerCase()));
      return products;
    });
  }

  Future<void> saveProduct(ProductModel product) async {
    await _collection.doc(product.idsanpham).set(product.toMap());
  }

  Future<void> deleteProduct(String idsanpham) async {
    await _collection.doc(idsanpham).delete();
  }

  Future<bool> existsProduct(String idsanpham) async {
    final doc = await _collection.doc(idsanpham).get();
    return doc.exists;
  }
}
