import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

class ProfileService {
  ProfileService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Mengembalikan null jika pengguna membatalkan.
  Future<Uint8List?> pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 900,
      maxHeight: 900,
      imageQuality: 85,
    );
    if (picked == null) return null;
    return picked.readAsBytes();
  }
}
