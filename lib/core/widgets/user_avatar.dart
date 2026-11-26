import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../utils/image_url.dart';
import '../utils/profile_text.dart';

/// A round avatar: the person's photo when there is a usable link, otherwise
/// their initials. Google Drive sharing links are converted to direct image
/// URLs for display. While the photo loads, the initials and a small spinner
/// show; if the photo cannot be loaded, the initials stay.
class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 24,
    this.onLoadFailed,
  });

  final String name;
  final String? photoUrl;
  final double radius;

  /// Called once when every way of loading the photo has failed.
  final VoidCallback? onLoadFailed;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  int _attempt = 0;
  bool _failed = false;

  @override
  void didUpdateWidget(UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoUrl != widget.photoUrl) {
      _attempt = 0;
      _failed = false;
    }
  }

  void _onImageError(String failedUrl) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final candidates = photoCandidates(widget.photoUrl);
      if (_attempt >= candidates.length || candidates[_attempt] != failedUrl) {
        return;
      }
      if (_attempt + 1 < candidates.length) {
        setState(() => _attempt += 1);
      } else if (!_failed) {
        setState(() => _failed = true);
        widget.onLoadFailed?.call();
      }
    });
  }

  Widget _initials() {
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: AppColors.royalBlue,
      child: Text(
        initialsOf(widget.name),
        style: TextStyle(
          color: AppColors.white,
          fontWeight: FontWeight.w700,
          fontSize: widget.radius * 0.75,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final candidates = photoCandidates(widget.photoUrl);
    if (candidates.isEmpty || _failed || _attempt >= candidates.length) {
      return _initials();
    }

    final url = candidates[_attempt];
    final size = widget.radius * 2;

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Image.network(
          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
          url,
          key: ValueKey(url),
          width: size,
          height: size,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Stack(
              alignment: Alignment.center,
              children: [
                _initials(),
                SizedBox(
                  width: widget.radius,
                  height: widget.radius,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                ),
              ],
            );
          },
          errorBuilder: (context, error, stackTrace) {
            _onImageError(url);
            return _initials();
          },
        ),
      ),
    );
  }
}