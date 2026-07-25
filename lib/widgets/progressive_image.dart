import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Instagram-style progressive image loader.
///
/// Renders three layers stacked: a soft branded gradient floor (so the
/// box never goes black), the small [previewUrl] blurred (loads fast,
/// looks alive immediately), and the sharp [largeUrl] crossfading on
/// top once it finishes downloading. Both URLs are byte-cached on disk
/// by [CachedNetworkImage].
///
/// Use cases:
///   - Pair of small + large URLs from any image API (Pixabay returns
///     webformatURL + largeImageURL; Unsplash thumb/full; etc.)
///   - Single URL — pass [largeUrl] only; you skip the blur stage but
///     still get the gradient placeholder + smooth fade.
///
/// Example:
///   ProgressiveImage(
///     largeUrl: photo.fullUrl,
///     previewUrl: photo.thumbUrl,
///   )
class ProgressiveImage extends StatelessWidget {
  final String? largeUrl;
  final String? previewUrl;
  final BoxFit fit;
  final double blurSigma;
  final Color fallbackColor;

  const ProgressiveImage({
    super.key,
    required this.largeUrl,
    this.previewUrl,
    this.fit = BoxFit.cover,
    this.blurSigma = 12,
    this.fallbackColor = const Color(0xFF222222),
  });

  @override
  Widget build(BuildContext context) {
    final large = largeUrl;
    if (large == null || large.isEmpty) {
      return _SoftPlaceholder(fallback: fallbackColor);
    }

    final preview = previewUrl;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Soft gradient floor — visible until even the preview lands.
        _SoftPlaceholder(fallback: fallbackColor),

        // 2. Blurred small preview — loads fast, fades in.
        if (preview != null && preview.isNotEmpty)
          CachedNetworkImage(
            imageUrl: preview,
            fit: fit,
            fadeInDuration: const Duration(milliseconds: 200),
            placeholder: (_, __) => const SizedBox.shrink(),
            errorWidget: (_, __, ___) => const SizedBox.shrink(),
            imageBuilder: (context, provider) => ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: blurSigma,
                sigmaY: blurSigma,
                tileMode: TileMode.decal,
              ),
              child: Image(image: provider, fit: fit),
            ),
          ),

        // 3. Sharp full-res image — crossfades in once downloaded.
        CachedNetworkImage(
          imageUrl: large,
          fit: fit,
          fadeInDuration: const Duration(milliseconds: 450),
          fadeOutDuration: const Duration(milliseconds: 200),
          placeholder: (_, __) => const SizedBox.shrink(),
          errorWidget: (_, __, ___) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Branded gradient floor shown before any pixels arrive. Subtle enough
/// to feel like part of the photo, not a "loading" state.
class _SoftPlaceholder extends StatelessWidget {
  final Color fallback;
  const _SoftPlaceholder({required this.fallback});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            fallback.withValues(alpha: 0.85),
            fallback.withValues(alpha: 0.55),
            fallback.withValues(alpha: 0.85),
          ],
        ),
      ),
    );
  }
}
