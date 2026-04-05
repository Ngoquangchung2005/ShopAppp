import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/ollama_config.dart';

class AiService {
  Future<Map<String, dynamic>> suggestProduct(String userPrompt) async {
    final url = Uri.parse('$ollamaBaseUrl/api/generate');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': ollamaModel,
        'prompt': '''
Bạn là trợ lý nhập liệu cho app QChungShop.

Nhiệm vụ:
- Chỉ trả về đúng 1 JSON object.
- Không giải thích, không markdown, không thêm chữ ngoài JSON.
- Dựa vào mô tả người dùng để gợi ý:
  - "tensp": tên sản phẩm ngắn gọn, tự nhiên, bán được
  - "loaisp": loại sản phẩm phù hợp
  - "gia": giá bán VND dạng số nguyên
- Nếu không chắc về giá thì đặt "gia": null
- Không bịa các thông số kỹ thuật không có trong mô tả
- Không dùng tên quá chung chung như "Sản phẩm mới", "Hàng đẹp", "Mặt hàng"
- "loaisp" phải ngắn gọn, ví dụ: Giày dép, Phụ kiện, Gia dụng, Điện tử, Thời trang, Mỹ phẩm

Ví dụ JSON hợp lệ:
{
  "tensp": "Giày chạy bộ nam đế êm",
  "loaisp": "Giày dép",
  "gia": 890000
}

Mô tả người dùng:
$userPrompt
''',
        'stream': false,
        'format': 'json',
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('AI trả về lỗi: ${response.body}');
    }

    final data = jsonDecode(response.body);
    final raw = (data['response'] ?? '').toString().trim();

    if (raw.isEmpty) {
      throw Exception('AI không trả về dữ liệu.');
    }

    final parsed = jsonDecode(raw);

    String cleanText(dynamic value) {
      var text = (value ?? '').toString().trim();

      text = text.replaceAll(RegExp(r'[`*_#]'), '');
      text = text.replaceAll(RegExp(r'\s+'), ' ');
      text = text.replaceAll('"', '');

      return text;
    }

    int? cleanPrice(dynamic value) {
      if (value == null) return null;
      if (value is num) {
        final result = value.toInt();
        return result > 0 ? result : null;
      }

      final digits = value.toString().replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isEmpty) return null;

      final price = int.tryParse(digits);
      if (price == null || price <= 0) return null;

      return price;
    }

    String normalizeCategory(String value) {
      final text = value.trim().toLowerCase();

      if (text.isEmpty) return '';

      if (text.contains('giay') || text.contains('dep') || text.contains('shoe')) {
        return 'Giày dép';
      }
      if (text.contains('phu kien') || text.contains('tui') || text.contains('vi')) {
        return 'Phụ kiện';
      }
      if (text.contains('gia dung') || text.contains('nha bep')) {
        return 'Gia dụng';
      }
      if (text.contains('dien tu') ||
          text.contains('tai nghe') ||
          text.contains('loa') ||
          text.contains('sac') ||
          text.contains('pin')) {
        return 'Điện tử';
      }
      if (text.contains('thoi trang') ||
          text.contains('ao') ||
          text.contains('quan') ||
          text.contains('dam')) {
        return 'Thời trang';
      }
      if (text.contains('my pham') ||
          text.contains('lam dep') ||
          text.contains('duong da')) {
        return 'Mỹ phẩm';
      }

      final cleaned = cleanText(value);
      if (cleaned.isEmpty) return '';
      if (cleaned.length > 30) return '';

      return cleaned;
    }

    final tensp = cleanText(parsed['tensp']);
    final loaisp = normalizeCategory(cleanText(parsed['loaisp']));
    final gia = cleanPrice(parsed['gia']);

    return {
      'tensp': tensp,
      'loaisp': loaisp,
      'gia': gia,
    };
  }
}