import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class ImageService {
  final ImagePicker _picker = ImagePicker();
  final FirebaseStorage _storage = FirebaseStorage.instance;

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

  // Upload an image to Firebase Storage
  // If offline or fails, return the local file path as a fallback
  Future<String> uploadItemImage(File imageFile, String fileName) async {
    try {
      final ref = _storage.ref().child('inventory_images').child('$fileName.jpg');
      
      // Start upload task
      final uploadTask = await ref.putFile(imageFile);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error uploading image to Firebase Storage: $e. Using local fallback.");
      // Return local file path. UI will detect this and show FileImage instead of NetworkImage.
      return imageFile.path;
    }
  }
}
