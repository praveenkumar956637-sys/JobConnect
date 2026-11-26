import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';

/// An honest placeholder for a page that is not built yet.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.message,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: EmptyState(icon: icon, title: 'Coming soon', message: message),
      ),
    );
  }
}