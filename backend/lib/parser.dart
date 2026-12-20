import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import 'models.dart';

const Map<String, String> _legacyMap = {
  'doc': 'docx',
  'ppt': 'pptx',
  'xls': 'xlsx',
};

/// Parses a document file into a list of [ParsedSection]s with locations.
Future<List<ParsedSection>> parseFile(String filePath) async {
  final file = File(filePath);
  final ext = p.extension(filePath).replaceFirst('.', '').toLowerCase();

  if (_legacyMap.containsKey(ext)) {
    final tmpDir = await Directory.systemTemp.createTemp('docmind_legacy_');
    try {
      final converted =
          await _convertLegacy(file, _legacyMap[ext]!, tmpDir.path);
      return await parseFile(converted.path);
    } finally {
      if (tmpDir.existsSync()) {
        await tmpDir.delete(recursive: true);
      }
    }
  }

  switch (ext) {
    case 'pdf':
      return await _parsePdf(file);
    case 'docx':
      return _parseDocx(await file.readAsBytes());
    case 'pptx':
      return _parsePptx(await file.readAsBytes());
    case 'xlsx':
      return _parseXlsx(await file.readAsBytes());
    case 'csv':
      return _parseCsv(await file.readAsString());
    case 'md':
      return _splitByHeadings(await file.readAsString());
    case 'html':
      final raw = await file.readAsString();
      final text = _stripHtml(raw).trim();
      return text.isEmpty
          ? []
          : [ParsedSection(text: text, location: 'Document')];
    case 'txt':
    case 'json':
    default:
      final text = (await file.readAsString()).trim();
      return text.isEmpty
          ? []
          : [ParsedSection(text: text, location: 'Document')];
  }
}

Future<File> _convertLegacy(
    File file, String targetExt, String outDir) async {
  final soffice = await _findExecutable(['soffice', 'libreoffice']);
  if (soffice == null) {
    final ext = p.extension(file.path).replaceFirst('.', '');
    throw Exception(
      'Cannot parse .$ext file: LibreOffice is not installed.',
    );
  }
  final result = await Process.run(
    soffice,
    ['--headless', '--convert-to', targetExt, '--outdir', outDir, file.path],
  );
  final stem = p.basenameWithoutExtension(file.path);
  final outFile = File(p.join(outDir, '$stem.$targetExt'));
  if (result.exitCode != 0 || !outFile.existsSync()) {
    final err = result.stderr.toString().trim();
    throw Exception(
      'LibreOffice conversion failed: ${err.isEmpty ? 'unknown error' : err}',
    );
  }
  return outFile;
}

Future<String?> _findExecutable(List<String> names) async {
  final cmd = Platform.isWindows ? 'where' : 'which';
  for (final name in names) {
    final res = await Process.run(cmd, [name]);
    if (res.exitCode == 0) {
      final line = res.stdout.toString().trim().split('\n').first.trim();
      if (line.isNotEmpty) return line;
    }
  }
  if (Platform.isWindows && names.contains('pdftotext')) {
    final localAppData = Platform.environment['LOCALAPPDATA'];
    if (localAppData != null && localAppData.isNotEmpty) {
      final pkgDir = Directory(p.join(localAppData, 'Microsoft', 'WinGet', 'Packages'));
      if (pkgDir.existsSync()) {
        for (final entry in pkgDir.listSync()) {
          if (entry is Directory &&
              p.basename(entry.path).toLowerCase().contains('poppler')) {
            for (final sub in entry.listSync(recursive: true)) {
              if (sub is File &&
                  p.basename(sub.path).toLowerCase() == 'pdftotext.exe') {
                return sub.path;
              }
            }
          }
        }
      }
    }
  }
  return null;
}

Future<List<ParsedSection>> _parsePdf(File file) async {
  final pdftotext = await _findExecutable(['pdftotext']);
  if (pdftotext == null) {
    throw Exception(
      'PDF parsing requires pdftotext (Poppler) to be installed and on PATH.',
    );
  }
  final res = await Process.run(
    pdftotext,
    ['-enc', 'UTF-8', file.path, '-'],
    stdoutEncoding: utf8,
  );
  if (res.exitCode != 0) {
    throw Exception('pdftotext failed: ${res.stderr}');
  }
  final raw = res.stdout as String;
  final pages = raw.split('\f');
  final sections = <ParsedSection>[];
  for (var i = 0; i < pages.length; i++) {
    final text = pages[i].trim();
    if (text.isNotEmpty) {
      sections.add(ParsedSection(text: text, location: 'Page ${i + 1}'));
    }
  }
  return sections;
}

List<ParsedSection> _parseDocx(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final docFile = archive.findFile('word/document.xml');
  if (docFile == null) return [];

  final xmlStr = utf8.decode(docFile.content as List<int>);
  final doc = XmlDocument.parse(xmlStr);
  final lines = <String>[];

  for (final pElem in doc.findAllElements('w:p')) {
    final styleElem = pElem.findAllElements('w:pStyle').firstOrNull;
    final styleVal = styleElem?.getAttribute('w:val') ?? '';
    final text = pElem
        .findAllElements('w:t')
        .map((e) => e.innerText)
        .join()
        .trim();
    if (text.isEmpty) continue;

    if (styleVal.toLowerCase().startsWith('heading')) {
      lines.add('# $text');
    } else {
      lines.add(text);
    }
  }

  return _splitByHeadings(lines.join('\n'));
}

List<ParsedSection> _parsePptx(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final slideRegex = RegExp(r'^ppt/slides/slide(\d+)\.xml$');
  final slides = <int, ArchiveFile>{};

  for (final file in archive.files) {
    final match = slideRegex.firstMatch(file.name);
    if (match != null) {
      slides[int.parse(match.group(1)!)] = file;
    }
  }

  final sortedNums = slides.keys.toList()..sort();
  final sections = <ParsedSection>[];
  for (final num in sortedNums) {
    final xmlStr = utf8.decode(slides[num]!.content as List<int>);
    final doc = XmlDocument.parse(xmlStr);
    final text = doc
        .findAllElements('a:t')
        .map((e) => e.innerText.trim())
        .where((t) => t.isNotEmpty)
        .join('\n')
        .trim();
    if (text.isNotEmpty) {
      sections.add(ParsedSection(text: text, location: 'Slide $num'));
    }
  }
  return sections;
}

List<ParsedSection> _parseXlsx(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);

  // Read shared strings
  final sharedStrings = <String>[];
  final ssFile = archive.findFile('xl/sharedStrings.xml');
  if (ssFile != null) {
    final ssDoc = XmlDocument.parse(utf8.decode(ssFile.content as List<int>));
    for (final si in ssDoc.findAllElements('si')) {
      sharedStrings.add(si.findAllElements('t').map((e) => e.innerText).join());
    }
  }

  // Read sheet names
  final sheetNames = <String>[];
  final wbFile = archive.findFile('xl/workbook.xml');
  if (wbFile != null) {
    final wbDoc = XmlDocument.parse(utf8.decode(wbFile.content as List<int>));
    for (final sheet in wbDoc.findAllElements('sheet')) {
      sheetNames.add(sheet.getAttribute('name') ?? 'Sheet');
    }
  }

  final sheetRegex = RegExp(r'^xl/worksheets/sheet(\d+)\.xml$');
  final sheetFiles = <int, ArchiveFile>{};
  for (final file in archive.files) {
    final match = sheetRegex.firstMatch(file.name);
    if (match != null) {
      sheetFiles[int.parse(match.group(1)!)] = file;
    }
  }

  final sortedNums = sheetFiles.keys.toList()..sort();
  final sections = <ParsedSection>[];
  for (final num in sortedNums) {
    final name =
        (num - 1) < sheetNames.length ? sheetNames[num - 1] : 'Sheet$num';
    final xmlStr = utf8.decode(sheetFiles[num]!.content as List<int>);
    final doc = XmlDocument.parse(xmlStr);
    final rowsText = <String>[];

    for (final row in doc.findAllElements('row')) {
      final cells = <String>[];
      for (final c in row.findAllElements('c')) {
        final type = c.getAttribute('t');
        final vElem = c.findElements('v').firstOrNull;
        var val = vElem?.innerText ?? '';
        if (type == 's' && val.isNotEmpty) {
          final idx = int.tryParse(val);
          if (idx != null && idx < sharedStrings.length) {
            val = sharedStrings[idx];
          }
        }
        cells.add(val);
      }
      final line = cells.join(' | ').trim();
      if (line.isNotEmpty) rowsText.add(line);
    }

    final body = rowsText.join('\n').trim();
    if (body.isNotEmpty) {
      sections.add(ParsedSection(text: body, location: 'Sheet: $name'));
    }
  }
  return sections;
}

List<ParsedSection> _parseCsv(String text, {int rowsPerChunk = 50}) {
  final lines = text
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) return [];
  if (lines.length == 1) {
    return [ParsedSection(text: lines.first, location: 'Rows 1-1')];
  }

  final header = lines.first;
  final data = lines.sublist(1);
  final sections = <ParsedSection>[];
  for (var start = 0; start < data.length; start += rowsPerChunk) {
    final end = (start + rowsPerChunk).clamp(0, data.length);
    final batch = data.sublist(start, end);
    final loc = 'Rows ${start + 1}-$end';
    sections.add(ParsedSection(
      text: '$header\n${batch.join('\n')}',
      location: loc,
    ));
  }
  return sections;
}

List<ParsedSection> _splitByHeadings(String text, {String prefix = ''}) {
  final sections = <ParsedSection>[];
  var currentLoc = 'Document';
  var buf = <String>[];
  final headingRegex = RegExp(r'^(#{1,6})\s+(.+)$');

  for (final line in text.split(RegExp(r'\r?\n'))) {
    final match = headingRegex.firstMatch(line.trim());
    if (match != null) {
      final body = buf.join('\n').trim();
      if (body.isNotEmpty) {
        sections.add(ParsedSection(text: body, location: currentLoc));
      }
      final heading = match.group(2)!.trim();
      currentLoc = prefix.isNotEmpty ? '$prefix$heading' : heading;
      buf = [line];
    } else {
      buf.add(line);
    }
  }

  final body = buf.join('\n').trim();
  if (body.isNotEmpty) {
    sections.add(ParsedSection(text: body, location: currentLoc));
  }
  return sections;
}

String _stripHtml(String html) {
  return html
      .replaceAll(RegExp(r'<script[^>]*>.*?</script>', dotAll: true), ' ')
      .replaceAll(RegExp(r'<style[^>]*>.*?</style>', dotAll: true), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
}
