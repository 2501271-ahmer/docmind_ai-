import 'dart:io';

import 'package:dotenv/dotenv.dart';
import 'package:path/path.dart' as p;

/// Holds all environment and path settings for the DocuMind AI backend.
class AppConfig {
  final String baseDir;
  final String groqApiKey;
  final String groqModel;
  final String dbPath;
  final String uploadsDir;
  final int port;
  final String smtpHost;
  final int smtpPort;
  final String smtpUser;
  final String smtpPass;
  final String smtpFrom;
  final String brevoApiKey;
  final String resendApiKey;

  bool get isSmtpConfigured =>
      smtpHost.isNotEmpty &&
      smtpUser.isNotEmpty &&
      smtpPass.isNotEmpty &&
      !smtpUser.contains('your_email') &&
      !smtpPass.contains('your_app_password');

  bool get isEmailConfigured =>
      brevoApiKey.isNotEmpty || resendApiKey.isNotEmpty || isSmtpConfigured;

  static const int maxFileSize = 20 * 1024 * 1024; // 20 MB
  static const Set<String> allowedExts = {
    'pdf',
    'docx',
    'doc',
    'pptx',
    'ppt',
    'xlsx',
    'xls',
    'csv',
    'txt',
    'md',
    'json',
    'html',
  };

  AppConfig._({
    required this.baseDir,
    required this.groqApiKey,
    required this.groqModel,
    required this.dbPath,
    required this.uploadsDir,
    required this.port,
    required this.smtpHost,
    required this.smtpPort,
    required this.smtpUser,
    required this.smtpPass,
    required this.smtpFrom,
    required this.brevoApiKey,
    required this.resendApiKey,
  });

  /// Loads settings from `.env` in [baseDir] (if present) and process env.
  factory AppConfig.load([String? customBaseDir]) {
    final dir = customBaseDir ?? Directory.current.path;
    final envFile = File(p.join(dir, '.env'));
    final dotEnv = DotEnv(includePlatformEnvironment: true);
    if (envFile.existsSync()) {
      dotEnv.load([envFile.path]);
    }

    final apiKey = dotEnv['GROQ_API_KEY'] ?? '';
    final model = dotEnv['GROQ_MODEL']?.isNotEmpty == true
        ? dotEnv['GROQ_MODEL']!
        : 'llama-3.3-70b-versatile';
    final port = int.tryParse(dotEnv['PORT'] ?? '8000') ?? 8000;
    final smtpHost = dotEnv['SMTP_HOST'] ?? 'smtp.gmail.com';
    final smtpPort = int.tryParse(dotEnv['SMTP_PORT'] ?? '587') ?? 587;
    final smtpUser = (dotEnv['SMTP_USER'] ?? '').trim();
    final smtpPass = (dotEnv['SMTP_PASS'] ?? '').replaceAll(' ', '').trim();
    final smtpFrom = (dotEnv['SMTP_FROM'] ?? smtpUser).trim();
    final brevoApiKey = (dotEnv['BREVO_API_KEY'] ?? '').trim();
    final resendApiKey = (dotEnv['RESEND_API_KEY'] ?? '').trim();

    return AppConfig._(
      baseDir: dir,
      groqApiKey: apiKey,
      groqModel: model,
      dbPath: p.join(dir, 'docmind.db'),
      uploadsDir: p.join(dir, 'uploads'),
      port: port,
      smtpHost: smtpHost,
      smtpPort: smtpPort,
      smtpUser: smtpUser,
      smtpPass: smtpPass,
      smtpFrom: smtpFrom,
      brevoApiKey: brevoApiKey,
      resendApiKey: resendApiKey,
    );
  }
}
