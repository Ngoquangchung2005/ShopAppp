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
Bạn là trợ lý cho app QChungShop.

Hãy chỉ trả về đúng JSON theo mẫu:
{
  "tensp": "",
  "loaisp": "",
  "gia": 0
}

Không giải thích gì thêm.

Mô tả: $userPrompt
''',
        'stream': false,
        'format': 'json',
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('AI tra ve loi: ${response.body}');
    }

    final data = jsonDecode(response.body);
    final raw = (data['response'] ?? '').toString().trim();

    final parsed = jsonDecode(raw);

    return {
      'tensp': parsed['tensp']?.toString() ?? '',
      'loaisp': parsed['loaisp']?.toString() ?? '',
      'gia': parsed['gia'] is num
          ? (parsed['gia'] as num).toInt()
          : int.tryParse(parsed['gia']?.toString() ?? ''),
    };
  }
}