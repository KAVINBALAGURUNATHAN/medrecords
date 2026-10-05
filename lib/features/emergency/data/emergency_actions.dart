import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// The `tel:` link for [phone] as typed: spaces, dashes, dots and brackets
/// are dropped; digits, a leading "+", "*", "#" and "," (pause) are kept.
/// Null when no digit is left.
Uri? telUri(String phone) {
  final trimmed = phone.trim();
  final plus = trimmed.startsWith('+') ? '+' : '';
  final rest = trimmed.replaceAll(RegExp(r'[^0-9*#,]'), '');
  if (!rest.contains(RegExp(r'[0-9]'))) return null;
  return Uri(scheme: 'tel', path: '$plus$rest');
}

/// Opens the phone app with a number filled in. The user still taps call.
abstract interface class PhoneDialer {
  /// False when nothing could handle the link.
  Future<bool> dial(Uri tel);
}

class UrlLauncherDialer implements PhoneDialer {
  const UrlLauncherDialer();

  @override
  Future<bool> dial(Uri tel) => launchUrl(tel);
}

/// Hands plain text to the OS share sheet or the clipboard. The app
/// uploads nothing.
abstract interface class TextSharer {
  bool get canShare;

  Future<void> share(String text, {required String subject, Rect? origin});

  Future<void> copy(String text);
}

class OsTextSharer implements TextSharer {
  const OsTextSharer();

  @override
  bool get canShare =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows);

  @override
  Future<void> share(String text, {required String subject, Rect? origin}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject, sharePositionOrigin: origin));
  }

  @override
  Future<void> copy(String text) => Clipboard.setData(ClipboardData(text: text));
}
