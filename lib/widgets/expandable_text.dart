import 'package:flutter/material.dart';

/// Displays long content in a compact preview with an accessible
/// expand/collapse control. The original text is never modified.
class ArvinExpandableText extends StatefulWidget {
  const ArvinExpandableText({
    super.key,
    required this.text,
    this.maxLines = 2,
    this.style,
    this.moreLabel = 'بیشتر ↓',
    this.lessLabel = 'کمتر ↑',
    this.textKey,
  }) : assert(maxLines > 0);

  final String text;
  final int maxLines;
  final TextStyle? style;
  final String moreLabel;
  final String lessLabel;
  final Key? textKey;

  @override
  State<ArvinExpandableText> createState() => _ArvinExpandableTextState();
}

class _ArvinExpandableTextState extends State<ArvinExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final style = widget.style ?? DefaultTextStyle.of(context).style;

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: widget.maxLines,
        )..layout(maxWidth: constraints.maxWidth);

        final overflows = painter.didExceedMaxLines;
        painter.dispose();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              key: widget.textKey,
              style: style,
              maxLines: _expanded ? null : widget.maxLines,
              overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            ),
            if (overflows)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(_expanded ? widget.lessLabel : widget.moreLabel),
                ),
              ),
          ],
        );
      },
    );
  }
}
