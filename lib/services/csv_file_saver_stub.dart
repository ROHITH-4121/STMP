import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<String?> saveCsvFile(String contents, String fileName) async {
  try {
    Directory directory;
    if (Platform.isAndroid) {
      final externalDirectories = await getExternalStorageDirectories();
      directory = externalDirectories?.first ??
          await getApplicationDocumentsDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }
    final exportDirectory = Directory('${directory.path}/STM_Exports');
    await exportDirectory.create(recursive: true);
    final file = File('${exportDirectory.path}/$fileName');
    await file.writeAsString(contents, encoding: utf8, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}
