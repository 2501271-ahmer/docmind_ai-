import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';

/// Sends a formatted HTML + plain-text login or registration notification email.
Future<bool> sendAuthNotificationEmail(
  AppConfig config, {
  required String toEmail,
  required String event,
}) async {
  if (!config.isEmailConfigured || toEmail.trim().isEmpty) {
    return false;
  }

  final isRegister = event == 'register';
  final subject = isRegister
      ? 'Welcome to DocuMind AI — Your Account is Ready!'
      : 'DocuMind AI — Successful Login Notification';

  final now = DateTime.now().toLocal();
  final timeStr = now.toString().split('.').first;
  final greetingName = toEmail.split('@').first;
  final fromEmail =
      config.smtpFrom.isNotEmpty ? config.smtpFrom : config.smtpUser;

  final badgeText = isRegister ? 'ACCOUNT CREATED' : 'LOGIN CONFIRMED';
  final headingText = isRegister
      ? 'Welcome to DocuMind AI, $greetingName!'
      : 'You are signed in, $greetingName!';
  final introText = isRegister
      ? 'Your personal DocuMind AI workspace has been created successfully. Everything you upload is kept private to your account — ready whenever you want to read, ask, or study.'
      : 'This is a quick confirmation that your DocuMind AI account was just signed in successfully. Your personal documents and chat sessions are ready to continue.';

  final plainBody = '''
$headingText
========================================

$introText

Account: $toEmail
Event:   $badgeText
Time:    $timeStr

What you can do with DocuMind AI:
1. Upload Your Documents — PDF, DOCX, PPTX, XLSX, CSV, TXT, MD, HTML & more.
2. Ask Questions with Citations — Get grounded answers linked straight to the exact page or section.
3. Per-Document Sessions — Every file keeps its own saved chat history so nothing ever mixes up.
4. Study Smarter — Generate Summaries, interactive Quizzes, Flashcards, and Story-Based Learning in one click.
5. Custom Themes — Switch between Light, Dark, or your own custom accent color in Settings.

How to get started:
- Step 1: Go to Documents and upload a file (drag & drop or Browse).
- Step 2: Wait a moment until its status turns Ready.
- Step 3: Click Chat, Study, or Story on that document to start learning.

Security Note:
If you did not perform this ${isRegister ? 'registration' : 'sign-in'}, please change your password right away.

— The DocuMind AI Team
''';

  final htmlBody = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>$subject</title>
</head>
<body style="margin:0;padding:0;background-color:#f4f2f7;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#1f1a24;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color:#f4f2f7;padding:32px 12px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="max-width:600px;background-color:#ffffff;border-radius:18px;overflow:hidden;border:1px solid #e6e0ee;box-shadow:0 8px 28px rgba(31,26,36,0.08);">
          <!-- Gradient Header -->
          <tr>
            <td style="background:linear-gradient(135deg,#7c3aed 0%,#f97316 100%);padding:34px 32px;text-align:left;">
              <div style="display:inline-block;padding:5px 12px;border-radius:999px;background-color:rgba(255,255,255,0.2);color:#ffffff;font-size:11px;font-weight:700;letter-spacing:1.2px;margin-bottom:14px;">
                $badgeText
              </div>
              <h1 style="margin:0;color:#ffffff;font-size:26px;line-height:1.25;font-weight:800;letter-spacing:-0.4px;">
                $headingText
              </h1>
              <p style="margin:10px 0 0 0;color:rgba(255,255,255,0.92);font-size:14px;line-height:1.55;">
                Your Smart AI Document Assistant
              </p>
            </td>
          </tr>

          <!-- Intro & Details -->
          <tr>
            <td style="padding:28px 32px 8px 32px;">
              <p style="margin:0 0 18px 0;font-size:15px;line-height:1.6;color:#3b3442;">
                $introText
              </p>

              <!-- Account Info Box -->
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color:#faf8fc;border:1px solid #ebe5f2;border-radius:12px;margin-bottom:24px;">
                <tr>
                  <td style="padding:14px 18px;font-size:13px;line-height:1.7;color:#4a4252;">
                    <strong style="color:#1f1a24;">Account:</strong> $toEmail<br />
                    <strong style="color:#1f1a24;">Status:</strong> ${isRegister ? 'Account successfully created' : 'Successful login'}<br />
                    <strong style="color:#1f1a24;">Time:</strong> $timeStr
                  </td>
                </tr>
              </table>
            </td>
          </tr>

          <!-- What DocuMind AI Does -->
          <tr>
            <td style="padding:0 32px 8px 32px;">
              <h2 style="margin:0 0 12px 0;font-size:16px;font-weight:700;color:#1f1a24;">
                What you can do with DocuMind AI
              </h2>
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin-bottom:10px;">
                <tr>
                  <td style="padding:11px 14px;background-color:#fff8f3;border:1px solid #fde3cf;border-radius:10px;font-size:13.5px;line-height:1.5;color:#3b3442;">
                    <strong style="color:#c2410c;">1. Upload &amp; Organize Private Files</strong><br />
                    Add PDFs, Word docs, PowerPoint slides, Excel sheets, CSV, TXT, and more. Every user gets a completely private workspace.
                  </td>
                </tr>
              </table>
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin-bottom:10px;">
                <tr>
                  <td style="padding:11px 14px;background-color:#f6f3ff;border:1px solid #e4dcfb;border-radius:10px;font-size:13.5px;line-height:1.5;color:#3b3442;">
                    <strong style="color:#6d28d9;">2. Grounded Q&amp;A with Exact Citations</strong><br />
                    Ask questions in natural language and get accurate answers directly from your files with clickable page/section citations.
                  </td>
                </tr>
              </table>
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin-bottom:10px;">
                <tr>
                  <td style="padding:11px 14px;background-color:#f0fdf7;border:1px solid #d1f5e3;border-radius:10px;font-size:13.5px;line-height:1.5;color:#3b3442;">
                    <strong style="color:#047857;">3. Per-Document Chat Sessions &amp; History</strong><br />
                    Switch between documents cleanly — each file saves its own conversation history so topics never mix.
                  </td>
                </tr>
              </table>
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="margin-bottom:20px;">
                <tr>
                  <td style="padding:11px 14px;background-color:#f0f9ff;border:1px solid #d3ecfb;border-radius:10px;font-size:13.5px;line-height:1.5;color:#3b3442;">
                    <strong style="color:#0369a1;">4. Study Tools &amp; Story-Based Learning</strong><br />
                    Generate summaries, interactive quizzes, flashcards, and engaging learning stories tailored to your own documents.
                  </td>
                </tr>
              </table>
            </td>
          </tr>

          <!-- How to Get Started -->
          <tr>
            <td style="padding:0 32px 24px 32px;">
              <h2 style="margin:0 0 10px 0;font-size:16px;font-weight:700;color:#1f1a24;">
                How it works (3 quick steps)
              </h2>
              <ol style="margin:0;padding-left:18px;font-size:13.5px;line-height:1.8;color:#3b3442;">
                <li>Open <strong>Documents</strong> and upload a file (drag &amp; drop or click <em>Browse</em>).</li>
                <li>Wait a couple of seconds until the status badge turns <strong>Ready</strong>.</li>
                <li>Select <strong>Chat</strong>, <strong>Study</strong>, or <strong>Story</strong> to explore your document instantly.</li>
              </ol>
            </td>
          </tr>

          <!-- Security Notice -->
          <tr>
            <td style="padding:16px 32px;background-color:#faf8fc;border-top:1px solid #ebe5f2;">
              <p style="margin:0 0 6px 0;font-size:12.5px;line-height:1.5;color:#5c5366;">
                <strong>Security tip:</strong> If you didn&rsquo;t ${isRegister ? 'create this account' : 'sign in just now'}, please update your password immediately to keep your documents safe.
              </p>
              <p style="margin:0;font-size:12px;color:#8b8196;">
                &copy; ${now.year} DocuMind AI &middot; Sent automatically for your account security.
              </p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>
''';

  // Prefer HTTPS email APIs on cloud hosts (e.g. Render free tier blocks SMTP ports).
  if (config.brevoApiKey.isNotEmpty) {
    final senderEmail =
        fromEmail.isNotEmpty ? fromEmail : 'noreply@docmind.ai';
    final res = await http.post(
      Uri.parse('https://api.brevo.com/v3/smtp/email'),
      headers: {
        'api-key': config.brevoApiKey,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'sender': {'name': 'DocuMind AI', 'email': senderEmail},
        'to': [
          {'email': toEmail}
        ],
        'subject': subject,
        'htmlContent': htmlBody,
        'textContent': plainBody,
      }),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return true;
    }
    throw Exception('Brevo API error (${res.statusCode}): ${res.body}');
  }

  if (config.resendApiKey.isNotEmpty) {
    final sender = fromEmail.isNotEmpty
        ? 'DocuMind AI <$fromEmail>'
        : 'DocuMind AI <onboarding@resend.dev>';
    final res = await http.post(
      Uri.parse('https://api.resend.com/emails'),
      headers: {
        'Authorization': 'Bearer ${config.resendApiKey}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'from': sender,
        'to': [toEmail],
        'subject': subject,
        'html': htmlBody,
        'text': plainBody,
      }),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return true;
    }
    throw Exception('Resend API error (${res.statusCode}): ${res.body}');
  }

  if (!config.isSmtpConfigured) {
    return false;
  }

  final boundary = 'docmind_${DateTime.now().millisecondsSinceEpoch}';
  final safePlain = plainBody.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n');
  final safeHtml = htmlBody.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n');
  final encodedSubject =
      '=?UTF-8?B?${base64Encode(utf8.encode(subject))}?=';

  final message = [
    'From: DocuMind AI <$fromEmail>',
    'To: <$toEmail>',
    'Subject: $encodedSubject',
    'MIME-Version: 1.0',
    'Content-Type: multipart/alternative; boundary="$boundary"',
    '',
    '--$boundary',
    'Content-Type: text/plain; charset="utf-8"',
    'Content-Transfer-Encoding: 8bit',
    '',
    safePlain,
    '',
    '--$boundary',
    'Content-Type: text/html; charset="utf-8"',
    'Content-Transfer-Encoding: 8bit',
    '',
    safeHtml,
    '',
    '--$boundary--',
    '.',
  ].join('\r\n');

  final host = config.smtpHost;
  // Gmail supports direct SSL on port 465, which avoids STARTTLS socket upgrades.
  final port = (config.smtpPort == 587 && host.toLowerCase().contains('gmail.com'))
      ? 465
      : config.smtpPort;

  SecureSocket? secureSocket;

  Future<String> readResp(StreamIterator<String> lines) async {
    final buf = StringBuffer();
    while (await lines.moveNext().timeout(const Duration(seconds: 10))) {
      final line = lines.current;
      buf.writeln(line);
      if (line.length < 4 || line[3] == ' ') {
        return buf.toString().trim();
      }
    }
    throw Exception('SMTP connection closed unexpectedly');
  }

  Future<String> sendCmd(
    IOSink sink,
    StreamIterator<String> lines,
    String cmd,
    int expectedPrefix,
  ) async {
    sink.write('$cmd\r\n');
    await sink.flush();
    final resp = await readResp(lines);
    if (!resp.startsWith('$expectedPrefix')) {
      throw Exception('SMTP error on "$cmd": $resp');
    }
    return resp;
  }

  try {
    secureSocket = await SecureSocket.connect(
      host,
      port,
      timeout: const Duration(seconds: 12),
    );
    final lines = StreamIterator(
      secureSocket
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter()),
    );
    await readResp(lines);
    await sendCmd(secureSocket, lines, 'EHLO docmind.local', 2);
    await sendCmd(secureSocket, lines, 'AUTH LOGIN', 3);
    await sendCmd(
        secureSocket, lines, base64Encode(utf8.encode(config.smtpUser)), 3);
    await sendCmd(
        secureSocket, lines, base64Encode(utf8.encode(config.smtpPass)), 2);
    await sendCmd(secureSocket, lines, 'MAIL FROM:<$fromEmail>', 2);
    await sendCmd(secureSocket, lines, 'RCPT TO:<$toEmail>', 2);
    await sendCmd(secureSocket, lines, 'DATA', 3);
    await sendCmd(secureSocket, lines, message, 2);
    await sendCmd(secureSocket, lines, 'QUIT', 2);
    return true;
  } finally {
    await secureSocket?.close();
  }
}
