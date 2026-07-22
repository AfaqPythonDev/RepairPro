import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:repair_pro/utils/image_helper.dart';

class ImageService {
  final ImagePicker _picker = ImagePicker();

  // Pick an image from Camera or Gallery with optimized quality/resolution
  Future<XFile?> pickImage(ImageSource source) async {
    try {
      return await _picker.pickImage(
        source: source,
        maxWidth: 500,
        maxHeight: 500,
        imageQuality: 65,
      );
    } catch (e) {
      print("Error picking image: $e");
      return null;
    }
  }

  // Convert picked image to Base64 data string so it persists in cloud & survives app uninstallation
  Future<String> processImageForStorage(File imageFile) async {
    return await ImageHelper.fileToBase64(imageFile);
  }
}
