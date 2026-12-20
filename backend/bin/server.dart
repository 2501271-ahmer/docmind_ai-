import 'dart:io';

import 'package:docmind_backend/config.dart';
import 'package:docmind_backend/db.dart';
import 'package:docmind_backend/router.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

void main() async {
  final config = AppConfig.load();
  Directory(config.uploadsDir).createSync(recursive: true);

  final db = AppDatabase(config.dbPath);
  db.initDb();

  final handler = buildHandler(config, db);
  final server =
      await shelf_io.serve(handler, InternetAddress.anyIPv4, config.port);
  stdout.writeln(
      'DocuMind AI Dart backend listening on http://127.0.0.1:${server.port}');
}
