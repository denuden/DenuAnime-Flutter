import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class CustomImageNetwork extends StatelessWidget {
  final String imageUrl;
  final double height;
  final double? width;
  final BoxFit? boxFit;

  const CustomImageNetwork(
    this.imageUrl, {
    super.key,
    required this.height,
    this.width,
    this.boxFit,
  });

  @override
  Widget build(BuildContext context) {
    final placeholderColor = Theme.of(context).colorScheme.secondary;

    final broken = Container(
      color: placeholderColor,
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image),
    );
    final boxWidth = width ?? double.infinity;

    // no poster saved: same icon, without a request that can only fail
    if (imageUrl.isEmpty) {
      return SizedBox(height: height, width: boxWidth, child: broken);
    }

    return SizedBox(
      height: height,
      width: boxWidth,
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fit: boxFit ?? BoxFit.cover,
        progressIndicatorBuilder: (context, url, progress) => Container(
          color: placeholderColor,
          alignment: Alignment.center,
          child: CircularProgressIndicator(value: progress.progress),
        ),
        errorWidget: (context, url, error) {
          debugPrint('Image failed: $url ($error)');
          return broken;
        },
      ),
    );
  }
}
