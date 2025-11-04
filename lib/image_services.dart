import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

class ImageServices {
  Future<XFile?> pickImageFromGallery() async {
    final picker = ImagePicker();
    return await picker.pickImage(source: ImageSource.gallery);
  }

  Future<String?> compressAndConvertToBase64(File imageFile) async {
    try {
      final imageBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(imageBytes);
      if (image == null) return null;
      final resizedImage = img.copyResize(image, width: 500);
      final compressedBytes = img.encodeJpg(resizedImage, quality: 70);
      final base64String = base64Encode(compressedBytes);
      return base64String;
    } catch (e) {
      debugPrint("Gagal memproses gambar: $e");
      return null;
    }
  }
}
