class ProductModel {
  final String idsanpham;
  final String tensp;
  final String loaisp;
  final double gia;
  final String hinhanh;

  const ProductModel({
    required this.idsanpham,
    required this.tensp,
    required this.loaisp,
    required this.gia,
    required this.hinhanh,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    final rawPrice = map['gia'];
    final price = rawPrice is int
        ? rawPrice.toDouble()
        : rawPrice is double
            ? rawPrice
            : double.tryParse('$rawPrice') ?? 0;

    return ProductModel(
      idsanpham: map['idsanpham']?.toString() ?? '',
      tensp: map['tensp']?.toString() ?? '',
      loaisp: map['loaisp']?.toString() ?? '',
      gia: price,
      hinhanh: map['hinhanh']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idsanpham': idsanpham,
      'tensp': tensp,
      'loaisp': loaisp,
      'gia': gia,
      'hinhanh': hinhanh,
    };
  }

  ProductModel copyWith({
    String? idsanpham,
    String? tensp,
    String? loaisp,
    double? gia,
    String? hinhanh,
  }) {
    return ProductModel(
      idsanpham: idsanpham ?? this.idsanpham,
      tensp: tensp ?? this.tensp,
      loaisp: loaisp ?? this.loaisp,
      gia: gia ?? this.gia,
      hinhanh: hinhanh ?? this.hinhanh,
    );
  }
}
