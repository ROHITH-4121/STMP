import 'dart:convert';
import 'dart:async';
import 'dart:html' as html;

Future<String?> saveCsvFile(String contents, String fileName) async {
  try {
    final blob = html.Blob([utf8.encode(contents)], 'text/csv;charset=utf-8');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..download = fileName
      ..style.display = 'none';
    final body = html.document.body;
    if (body == null) return null;
    body.append(anchor);
    anchor.click();
    anchor.remove();
    // Let the browser start consuming the blob before releasing its URL.
    unawaited(Future<void>.delayed(
      const Duration(seconds: 2),
      () => html.Url.revokeObjectUrl(url),
    ));
    return fileName;
  } catch (_) {
    return null;
  }
}
