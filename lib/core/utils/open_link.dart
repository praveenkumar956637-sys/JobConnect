import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Only plain web links are ever opened.
Uri? safeWebUri(String? value) {
  if (value == null) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'https' && uri.scheme != 'http') return null;
  return uri;
}

/// Opens a website in the phone's browser, or shows a short message.
Future<void> openLink(BuildContext context, String? url) async {
  final messenger = ScaffoldMessenger.of(context);
  final uri = safeWebUri(url);
  var opened = false;
  if (uri != null) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
  }
  if (!opened) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open the link.')),
    );
  }
}