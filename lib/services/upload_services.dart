import 'dart:io';
import 'package:http/http.dart' as http;

class UploadService {
  final String baseUrl = 'http://192.168.29.232:5050'; // 👈 your Mac IP

  Future<void> uploadCloth({
    required String userId,
    required String category,
    required File imageFile,
  }) async {
    final uri = Uri.parse('$baseUrl/api/clothes/upload');
    final request = http.MultipartRequest('POST', uri)
      ..fields['userId'] = userId
      ..fields['category'] = category
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    try {
      final response = await request.send();
      final resBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        print('✅ Upload successful: $resBody');
      } else {
        print('❌ Upload failed: ${response.statusCode} - $resBody');
      }
    } catch (e) {
      print('⚠️ Upload error: $e');
    }
  }
}
