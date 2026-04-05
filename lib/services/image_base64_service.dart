import 'dart:convert';

import 'package:image_picker/image_picker.dart';

class ImageBase64Service {
  final ImagePicker _picker = ImagePicker();

  Future<String?> pickFromGalleryAsBase64() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 65,
      maxWidth: 1080,
    );

    if (image == null) {
      return null;
    }

    final bytes = await image.readAsBytes();
    return base64Encode(bytes);
  }
}
