import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// Picks an image file directly via a browser `<input type="file" accept="image/*">` element.
Future<Uint8List?> pickProfileImageBytes({bool fromCamera = false}) {
  final completer = Completer<Uint8List?>();
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = 'image/*'
    ..style.display = 'none';

  late final JSFunction onChange;
  late final JSFunction onCancel;

  void cleanup() {
    input.removeEventListener('change', onChange);
    input.removeEventListener('cancel', onCancel);
    input.remove();
  }

  Future<void> readSelectedFile() async {
    try {
      final files = input.files;
      if (files == null || files.length == 0) {
        cleanup();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final file = files.item(0);
      if (file == null) {
        cleanup();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final buffer = await file.arrayBuffer().toDart;
      final bytes = buffer.toDart.asUint8List();
      cleanup();
      if (!completer.isCompleted) {
        completer.complete(bytes.isEmpty ? null : bytes);
      }
    } catch (err) {
      cleanup();
      if (!completer.isCompleted) completer.completeError(err);
    }
  }

  onChange = ((web.Event _) {
    unawaited(readSelectedFile());
  }).toJS;

  onCancel = ((web.Event _) {
    cleanup();
    if (!completer.isCompleted) completer.complete(null);
  }).toJS;

  input.addEventListener('change', onChange);
  input.addEventListener('cancel', onCancel);
  web.document.body?.appendChild(input);
  input.click();
  return completer.future;
}
