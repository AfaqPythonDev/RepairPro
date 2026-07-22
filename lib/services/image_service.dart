import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class ImageService {
  final ImagePicker _picker = ImagePicker();

  // Pick an image from Camera or Gallery
  Future<XFile?> pickImage(ImageSource source) async {
    try {
      return await _picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 80,
      );
    } catch (e) {
      print("Error picking image: $e");
      return null;
    }
  }

  // Save image locally to app's documents directory
  Future<String> saveItemImage(File imageFile, String fileName) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${appDir.path}/item_images');
      if (!await imagesDir.exists()) {
        await imagesDir.create(recursive: true);
      }

      final ext = p.extension(imageFile.path).isNotEmpty
          ? p.extension(imageFile.path)
          : '.jpg';
      final savedFile = await imageFile.copy('${imagesDir.path}/$fileName$ext');
      return savedFile.path;
    } catch (e) {
      print("Error saving image locally: $e");
      // Return original file path as fallback
      return imageFile.path;
    }
  }
}
