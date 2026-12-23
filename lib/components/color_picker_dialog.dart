import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Dependency-free desktop HSV + Hex (`#RRGGBB`) color picker dialog.
class ColorPickerDialog extends StatefulWidget {
  static const Key hexInputKey = Key('color_picker_hex_input');
  static const Key confirmButtonKey = Key('color_picker_confirm_button');

  final String title;
  final Color initialColor;

  const ColorPickerDialog({
    super.key,
    required this.title,
    required this.initialColor,
  });

  static String formatHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static Color? parseHex(String raw) {
    String cleaned = raw.trim();
    if (cleaned.startsWith('#')) cleaned = cleaned.substring(1);
    if (cleaned.length != 6) return null;
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return null;
    return Color(0xFF000000 | parsed);
  }

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  static const int _svTexWidth = 128;
  static const int _svTexHeight = 64;

  static const List<Color> _quickSwatches = [
    Color(0xFFFFFFFF),
    Color(0xFFF3F4F6),
    Color(0xFFD1D5DB),
    Color(0xFF6B7280),
    Color(0xFF374151),
    Color(0xFF1F2937),
    Color(0xFF111827),
    Color(0xFF000000),
    Color(0xFF3B82F6),
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFEAB308),
    Color(0xFF22C55E),
    Color(0xFF14B8A6),
    Color(0xFF06B6D4),
  ];

  late HSVColor _hsv;
  late TextEditingController _hexController;
  String? _hexError;

  ui.Image? _svImage;
  double? _svImageHue;
  int _svGeneration = 0;

  @override
  void initState() {
    super.initState();
    final opaque = Color(0xFF000000 | (widget.initialColor.toARGB32() & 0x00FFFFFF));
    _hsv = HSVColor.fromColor(opaque);
    _hexController = TextEditingController(text: ColorPickerDialog.formatHex(opaque));
    _rebuildSvImageIfNeeded(_hsv.hue);
  }

  @override
  void dispose() {
    _svGeneration++;
    _svImage?.dispose();
    _svImage = null;
    _hexController.dispose();
    super.dispose();
  }

  Color get _currentColor => _hsv.toColor();

  void _rebuildSvImageIfNeeded(double hue) {
    if (_svImageHue != null && (_svImageHue! - hue).abs() < 0.05) return;
    _svImageHue = hue;
    final generation = ++_svGeneration;

    final hueColor = HSVColor.fromAHSV(1.0, hue % 360.0, 1.0, 1.0).toColor();
    final double hr = hueColor.r;
    final double hg = hueColor.g;
    final double hb = hueColor.b;

    final pixels = Uint8List(_svTexWidth * _svTexHeight * 4);
    int offset = 0;
    for (int y = 0; y < _svTexHeight; y++) {
      final double v = 1.0 - (y / (_svTexHeight - 1));
      for (int x = 0; x < _svTexWidth; x++) {
        final double s = x / (_svTexWidth - 1);
        final double invS = 1.0 - s;
        pixels[offset++] = ((v * (invS + s * hr)) * 255.0).round().clamp(0, 255);
        pixels[offset++] = ((v * (invS + s * hg)) * 255.0).round().clamp(0, 255);
        pixels[offset++] = ((v * (invS + s * hb)) * 255.0).round().clamp(0, 255);
        pixels[offset++] = 255;
      }
    }

    ui.decodeImageFromPixels(
      pixels,
      _svTexWidth,
      _svTexHeight,
      ui.PixelFormat.rgba8888,
      (ui.Image decoded) {
        if (!mounted || generation != _svGeneration) {
          decoded.dispose();
          return;
        }
        final previous = _svImage;
        setState(() => _svImage = decoded);
        previous?.dispose();
      },
    );
  }

  void _updateHsv(HSVColor next) {
    setState(() {
      _hsv = next;
      _hexError = null;
      final formatted = ColorPickerDialog.formatHex(next.toColor());
      if (_hexController.text.toUpperCase() != formatted) {
        _hexController.text = formatted;
      }
    });
    _rebuildSvImageIfNeeded(next.hue);
  }

  void _handleHexChanged(String value) {
    final parsed = ColorPickerDialog.parseHex(value);
    if (parsed == null) {
      setState(() => _hexError = 'Enter a 6-digit hex color (e.g. #5E81AC)');
      return;
    }
    final next = HSVColor.fromColor(parsed);
    setState(() {
      _hsv = next;
      _hexError = null;
    });
    _rebuildSvImageIfNeeded(next.hue);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _currentColor;
    final original = Color(0xFF000000 | (widget.initialColor.toARGB32() & 0x00FFFFFF));

    return AlertDialog(
      title: Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Saturation / Value Square ---
            LayoutBuilder(
              builder: (context, constraints) {
                const double height = 160;
                final double width = constraints.maxWidth;

                void pickAt(Offset localPos) {
                  final sat = (localPos.dx / width).clamp(0.0, 1.0);
                  final val = (1.0 - localPos.dy / height).clamp(0.0, 1.0);
                  _updateHsv(_hsv.withSaturation(sat).withValue(val));
                }

                return GestureDetector(
                  onPanDown: (d) => pickAt(d.localPosition),
                  onPanUpdate: (d) => pickAt(d.localPosition),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6.0),
                    child: SizedBox(
                      width: width,
                      height: height,
                      child: CustomPaint(
                        painter: _SvSquarePainter(
                          hue: _hsv.hue,
                          saturation: _hsv.saturation,
                          value: _hsv.value,
                          image: _svImage,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // --- Hue Bar (solid strips to avoid Impeller horizontal LinearGradient DPR bug) ---
            LayoutBuilder(
              builder: (context, constraints) {
                const double height = 24;
                final double width = constraints.maxWidth;

                void pickHueAt(Offset localPos) {
                  final ratio = (localPos.dx / width).clamp(0.0, 1.0);
                  // Keep just under 360 to avoid wrapping back to 0 when dragging to the right edge.
                  _updateHsv(_hsv.withHue((ratio * 359.99).clamp(0.0, 359.99)));
                }

                return GestureDetector(
                  onPanDown: (d) => pickHueAt(d.localPosition),
                  onPanUpdate: (d) => pickHueAt(d.localPosition),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: CustomPaint(
                      painter: _HueBarPainter(hue: _hsv.hue),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // --- Preview Swatch & Hex Input ---
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: original,
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(6.0)),
                            border: Border.all(color: theme.dividerColor),
                          ),
                        ),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: selected,
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(6.0)),
                            border: Border.all(color: theme.dividerColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('Old / New', style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: ColorPickerDialog.hexInputKey,
                    controller: _hexController,
                    style: const TextStyle(fontSize: 13.5, fontFamily: 'monospace'),
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Hex Color',
                      errorText: _hexError,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6.0)),
                    ),
                    onChanged: _handleHexChanged,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // --- Quick Swatches ---
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final swatch in _quickSwatches)
                  InkWell(
                    onTap: () => _updateHsv(HSVColor.fromColor(swatch)),
                    borderRadius: BorderRadius.circular(4.0),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: swatch,
                        borderRadius: BorderRadius.circular(4.0),
                        border: Border.all(
                          color: selected.toARGB32() == swatch.toARGB32()
                              ? theme.colorScheme.primary
                              : theme.dividerColor,
                          width: selected.toARGB32() == swatch.toARGB32() ? 2.0 : 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, null), child: const Text('Cancel')),
        ElevatedButton(
          key: ColorPickerDialog.confirmButtonKey,
          onPressed: _hexError == null ? () => Navigator.pop(context, selected) : null,
          child: const Text('Select'),
        ),
      ],
    );
  }
}

class _SvSquarePainter extends CustomPainter {
  final double hue;
  final double saturation;
  final double value;
  final ui.Image? image;

  const _SvSquarePainter({
    required this.hue,
    required this.saturation,
    required this.value,
    required this.image,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (image != null) {
      final src = Rect.fromLTWH(0, 0, image!.width.toDouble(), image!.height.toDouble());
      canvas.drawImageRect(image!, src, rect, Paint()..filterQuality = FilterQuality.medium);
    } else {
      // Lightweight solid-cell fallback for the initial frame before texture decode completes.
      const int cols = 16;
      const int rows = 12;
      final cellW = size.width / cols;
      final cellH = size.height / rows;
      final paint = Paint();
      for (int y = 0; y < rows; y++) {
        final v = 1.0 - (y / (rows - 1));
        for (int x = 0; x < cols; x++) {
          final s = x / (cols - 1);
          paint.color = HSVColor.fromAHSV(1.0, hue % 360.0, s, v).toColor();
          canvas.drawRect(Rect.fromLTWH(x * cellW, y * cellH, cellW + 0.5, cellH + 0.5), paint);
        }
      }
    }

    final cursor = Offset(saturation * size.width, (1.0 - value) * size.height);
    canvas.drawCircle(cursor, 7.0, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 2.0);
    canvas.drawCircle(cursor, 5.5, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2.0);
  }

  @override
  bool shouldRepaint(covariant _SvSquarePainter oldDelegate) {
    return oldDelegate.hue != hue ||
        oldDelegate.saturation != saturation ||
        oldDelegate.value != value ||
        oldDelegate.image != image;
  }
}

class _HueBarPainter extends CustomPainter {
  static const int _segments = 180;
  final double hue;

  const _HueBarPainter({required this.hue});

  @override
  void paint(Canvas canvas, Size size) {
    const double trackHeight = 14.0;
    final double trackTop = (size.height - trackHeight) / 2.0;
    final RRect trackRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, trackTop, size.width, trackHeight),
      const Radius.circular(7.0),
    );

    canvas.save();
    canvas.clipRRect(trackRRect);

    final double segW = size.width / _segments;
    final paint = Paint();
    for (int i = 0; i < _segments; i++) {
      final h = (i / (_segments - 1)) * 360.0;
      paint.color = HSVColor.fromAHSV(1.0, h % 360.0, 1.0, 1.0).toColor();
      canvas.drawRect(Rect.fromLTWH(i * segW, trackTop, segW + 0.75, trackHeight), paint);
    }
    canvas.restore();

    final double thumbRadius = 8.5;
    final double thumbX = ((hue % 360.0) / 360.0 * size.width).clamp(thumbRadius, size.width - thumbRadius);
    final Offset center = Offset(thumbX, size.height / 2.0);

    canvas.drawCircle(center, thumbRadius + 1.0, Paint()..color = Colors.black.withValues(alpha: 0.35));
    canvas.drawCircle(center, thumbRadius, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      thumbRadius - 2.5,
      Paint()..color = HSVColor.fromAHSV(1.0, hue % 360.0, 1.0, 1.0).toColor(),
    );
  }

  @override
  bool shouldRepaint(covariant _HueBarPainter oldDelegate) => oldDelegate.hue != hue;
}
