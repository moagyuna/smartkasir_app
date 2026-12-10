import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<bool> copyPngToWebClipboard(Uint8List pngBytes) async {
  try {
    final jsArray = pngBytes.toJS;
    final blobParts = [jsArray].toJS;
    final blob = web.Blob(
      blobParts,
      web.BlobPropertyBag(type: 'image/png'),
    );
    final itemData = <String, JSAny>{'image/png': blob}.jsify()! as JSObject;
    final clipboardItem = web.ClipboardItem(itemData);
    await web.window.navigator.clipboard.write([clipboardItem].toJS).toDart;
    return true;
  } catch (_) {
    return false;
  }
}