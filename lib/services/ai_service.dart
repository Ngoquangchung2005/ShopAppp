import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/openrouter_config.dart';

class AiService {
  static const List<String> _categories = [
    'Giày dép',
    'Thời trang',
    'Phụ kiện',
    'Điện tử',
    'Gia dụng',
    'Mỹ phẩm',
    'Khác',
  ];

  Future<Map<String, dynamic>?> suggestProductFromImage(String base64Uri) async {
    try {
      final prompt = '''
Bạn là một trợ lý ảo chuyên nhận diện sản phẩm.
Tôi sẽ cung cấp cho bạn một bức ảnh sản phẩm. Dựa vào ảnh, hãy trích xuất các thông tin sau và TRẢ VỀ CHÍNH XÁC MỘT ĐỐI TƯỢNG JSON MÀ THÔI, ĐỪNG THÊM BẤT KỲ VĂN BẢN NÀO KHÁC BÊN NGOÀI JSON.
Định dạng JSON yêu cầu:
{
  "idsanpham": "Sinh ra một mã ngắn VD: SP01, MOUSE01...",
  "tensp": "Tên sản phẩm dự đoán",
  "loaisp": "Chọn đúng 1 trong các chữ sau: ${_categories.join(', ')}",
  "gia": "Dự đoán giá tấp xỉ (chỉ viết số, không viết chữ đ hay vnd. Ví dụ: 50000)"
}
Nếu bạn không rõ, hãy dự đoán hợp lý nhất có thể.
''';

      String imageUrl = base64Uri.trim();

      if (!imageUrl.startsWith('http') &&
          !imageUrl.startsWith('data:image/')) {
        imageUrl = 'data:image/jpeg;base64,$imageUrl';
      }

      final response = await http.post(
        Uri.parse('$openRouterBaseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $openRouterApiKey',
          'HTTP-Referer': 'https://reactnativecrud.app',
          'X-Title': 'React Native CRUD',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': openRouterModel,
          'response_format': {'type': 'json_object'},
          'messages': [
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': prompt},
                {
                  'type': 'image_url',
                  'image_url': {'url': imageUrl}
                }
              ]
            }
          ]
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        // ignore: avoid_print
        print('OpenRouter API Error: ${response.body}');
        return null;
      }

      final data = jsonDecode(response.body);
      final content =
          data['choices']?[0]?['message']?['content']?.toString() ?? '';

      try {
        final parsed = jsonDecode(content);

        final rawCategory = (parsed['loaisp'] ?? '').toString().trim();
        final normalizedCategory = _categories.contains(rawCategory)
            ? rawCategory
            : _categories.first;

        final rawId = (parsed['idsanpham'] ?? 'SP001').toString().trim();
        final rawName = (parsed['tensp'] ?? '').toString().trim();
        final rawPrice = (parsed['gia'] ?? '0').toString();

        return {
          'idsanpham': rawId.isEmpty ? 'SP001' : rawId,
          'tensp': rawName,
          'loaisp': normalizedCategory,
          'gia': rawPrice.replaceAll(RegExp(r'[^0-9]'), '').isEmpty
              ? '0'
              : rawPrice.replaceAll(RegExp(r'[^0-9]'), ''),
        };
      } catch (e) {
        // ignore: avoid_print
        print('Lỗi parse JSON từ AI: $e, content=$content');
        return null;
      }
    } catch (error) {
      // ignore: avoid_print
      print('Lỗi khi gọi OpenRouter: $error');
      return null;
    }
  }

  Future<Map<String, dynamic>?> suggestProduct(String promptText) async {
    try {
      final prompt = '''
Bạn là trợ lý nhập liệu sản phẩm.
Hãy trả về CHÍNH XÁC 1 JSON object, không thêm gì ngoài JSON.

{
  "tensp": "Tên sản phẩm",
  "loaisp": "Chọn đúng 1 trong các chữ sau: ${_categories.join(', ')}",
  "gia": "Chỉ viết số"
}

Mô tả người dùng:
$promptText
''';

      final response = await http.post(
        Uri.parse('$openRouterBaseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $openRouterApiKey',
          'HTTP-Referer': 'https://reactnativecrud.app',
          'X-Title': 'React Native CRUD',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': openRouterModel,
          'response_format': {'type': 'json_object'},
          'messages': [
            {
              'role': 'user',
              'content': prompt,
            }
          ]
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        // ignore: avoid_print
        print('OpenRouter API Error: ${response.body}');
        return null;
      }

      final data = jsonDecode(response.body);
      final content =
          data['choices']?[0]?['message']?['content']?.toString() ?? '';

      final parsed = jsonDecode(content);

      final rawCategory = (parsed['loaisp'] ?? '').toString().trim();
      final normalizedCategory = _categories.contains(rawCategory)
          ? rawCategory
          : _categories.first;

      return {
        'tensp': (parsed['tensp'] ?? '').toString().trim(),
        'loaisp': normalizedCategory,
        'gia': (parsed['gia'] ?? '0').toString().replaceAll(RegExp(r'[^0-9]'), ''),
      };
    } catch (e) {
      // ignore: avoid_print
      print('Lỗi AI text: $e');
      return null;
    }
  }
}