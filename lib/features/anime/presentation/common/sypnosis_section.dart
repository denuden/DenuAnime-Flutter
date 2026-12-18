import 'package:denuanime/theme/dark_mode.dart';
import 'package:denuanime/utils/reveal_section.dart';
import 'package:flutter/material.dart';

/* *
* USED IN; 
*  anime details view -> collapsable sypnpsis section
*/
class SypnosisSection extends StatefulWidget {
  final String synopsis;

  const SypnosisSection({super.key, required this.synopsis});

  @override
  State<SypnosisSection> createState() => _SypnosisSectionState();
}

class _SypnosisSectionState extends State<SypnosisSection> {
  bool _expanded = false;
  final GlobalKey _sectionKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: _sectionKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          alignment: Alignment.topLeft,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Text(
            widget.synopsis.isEmpty ? "Nondescript" : widget.synopsis,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: white, height: 1.5),
            maxLines: _expanded ? null : 5,
            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          ),
        ),

        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              if (_expanded) {
                revealSectionTop(_sectionKey);
              }
              setState(() {
                _expanded = !_expanded;
              });
            },
            child: Text(
              _expanded ? "Hide" : "See more",
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
