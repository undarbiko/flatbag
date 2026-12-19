import 'package:flutter/material.dart';

/// Displays the selected application's name in a contextual header panel.
///
/// When [onTap] is provided, hovering shows a pointer cursor, underline, and tooltip so the user
/// can click to scroll the active list or grid directly to the selected application.
class SelectedAppHeaderTitle extends StatefulWidget {
  static const Key clickableTitleKey = Key('selected_app_header_title');

  final String title;
  final Color color;
  final VoidCallback? onTap;
  final String tooltip;

  const SelectedAppHeaderTitle({
    super.key,
    required this.title,
    required this.color,
    this.onTap,
    this.tooltip = 'Scroll to selected app',
  });

  @override
  State<SelectedAppHeaderTitle> createState() => _SelectedAppHeaderTitleState();
}

class _SelectedAppHeaderTitleState extends State<SelectedAppHeaderTitle> {
  bool _isHovered = false;

  @override
  void didUpdateWidget(covariant SelectedAppHeaderTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && _isHovered) {
      _isHovered = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isInteractive = widget.onTap != null;
    final text = Text(
      widget.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: widget.color,
        decoration: isInteractive && _isHovered ? TextDecoration.underline : TextDecoration.none,
        decorationColor: widget.color,
      ),
    );

    if (!isInteractive) {
      return text;
    }

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          key: SelectedAppHeaderTitle.clickableTitleKey,
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: text,
        ),
      ),
    );
  }
}
