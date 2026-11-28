import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/annotation.dart';
import '../../l10n/generated/app_localizations.dart';
import 'annotation_placement.dart' show annotationTextStyle;

/// The field for typing an annotation text (#570), placed with its top left
/// corner at [at] on a page [width] wide and [lift] higher so the on-screen
/// keyboard does not cover it. A tap beside it calls [onTapOutside], the
/// check button [onDone].
class AnnotationTextField extends StatelessWidget {
  const AnnotationTextField({
    super.key,
    required this.at,
    required this.width,
    required this.lift,
    required this.size,
    required this.color,
    required this.controller,
    required this.focusNode,
    required this.fieldKey,
    required this.onTapOutside,
    required this.onDone,
  });

  final Offset at;
  final double width;
  final double lift;

  /// The text size and its colour on the page.
  final double size;
  final Color color;

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Key of the [TextField], to measure it for [lift].
  final GlobalKey fieldKey;
  final TapRegionCallback onTapOutside;
  final VoidCallback onDone;

  static const _pad = 6.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final left = (at.dx - _pad)
        .clamp(0.0, math.max(0.0, width - 160))
        .toDouble();
    return Positioned(
      left: left,
      top: at.dy - _pad - lift,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: math.max(160.0, width - left)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.85),
                  border: Border.all(color: color, width: 1.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_pad - 1.5),
                  child: IntrinsicWidth(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: size * 4),
                      child: TextField(
                        key: fieldKey,
                        controller: controller,
                        focusNode: focusNode,
                        style: annotationTextStyle(size, color: color),
                        cursorColor: color,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 1,
                        maxLines: null,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(
                            annotationTextMaxLength,
                          ),
                        ],
                        decoration: InputDecoration.collapsed(
                          hintText: l10n.annotationTextHint,
                          hintStyle: annotationTextStyle(
                            size,
                            color: color.withValues(alpha: 0.45),
                          ),
                        ),
                        onTapOutside: onTapOutside,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton.filled(
              key: const Key('annotation-text-done'),
              tooltip: l10n.annotationDone,
              icon: const Icon(Icons.check),
              onPressed: onDone,
            ),
          ],
        ),
      ),
    );
  }
}
