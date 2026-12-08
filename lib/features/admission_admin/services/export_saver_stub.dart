import 'dart:typed_data';

Future<String> saveExportBytes({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) async {
  return 'Prepared $fileName (${bytes.length} bytes)';
}
