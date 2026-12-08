import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Saves [content] as a file in the browser (admin panel is web-only).
void downloadTextFile(String filename, String content, {String mime = 'text/csv'}) {
  final blob = web.Blob([content.toJS].toJS, web.BlobPropertyBag(type: '$mime;charset=utf-8'));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  link.click();
  web.URL.revokeObjectURL(url);
}
