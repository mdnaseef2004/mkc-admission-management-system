import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

Future<Uint8List?> pickProfileImageBytes({bool fromCamera = false}) async {
  final picker = ImagePicker();
  final picked = await picker.pickImage(
    source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 720,
    maxHeight: 720,
    imageQuality: 85,
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  return bytes.isEmpty ? null : bytes;
}
