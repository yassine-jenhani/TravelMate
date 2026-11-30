import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Network image with a loader and a placeholder when the link is empty or broken.
class DestinationImage extends StatelessWidget {
  const DestinationImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.radius = 16,
  });

  final String url;
  final double? width;
  final double? height;
  final double radius;

  Widget _placeholder() => Container(
    color: AppColors.primary.withValues(alpha: 0.1),
    child: Center(
      child: Icon(Icons.landscape_outlined,
          size: 32, color: AppColors.primary.withValues(alpha: 0.5)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: url.isEmpty
            ? _placeholder()
            : Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
          loadingBuilder: (_, child, progress) => progress == null
              ? child
              : Container(
            color: AppColors.primary.withValues(alpha: 0.06),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}