import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';

/// Round profile photo, or the first letter of [name] when there is no photo,
/// while it loads, or when it fails to load.
class UserAvatar extends StatelessWidget {
  final String name;

  /// A web address, or the path of a photo kept on this phone.
  final String? photo;
  final double size;

  const UserAvatar({super.key, required this.name, this.photo, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final url = photo ?? '';
    final letter = Center(
      // shrinks the letter to fit when the phone uses large text
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          // characters: an emoji is several code units, [0] would split it
          name.trim().isEmpty
              ? '?'
              : name.trim().characters.first.toUpperCase(),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: primary,
            fontSize: size / 2.25,
          ),
        ),
      ),
    );

    // the name is always written next to it
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: primary, width: 3),
        ),
        child: url.isEmpty
            ? letter
            : ClipOval(
                child: url.startsWith('/')
                    ? Image.file(
                        File(url),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => letter,
                      )
                    : CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => letter,
                        errorWidget: (_, _, _) => letter,
                      ),
              ),
      ),
    );
  }
}
