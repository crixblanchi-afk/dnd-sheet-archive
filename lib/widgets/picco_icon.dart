import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';

// Same 24-unit drawings as the reader in tools/picco/dnd.js.
enum PiccoIcon {
  person('M7 8a5 5 0 1 0 10 0a5 5 0 1 0-10 0 M3 22a9 7 0 0 1 18 0'),
  heart('M12 21 4 13C-3 5 7 0 12 7 17 0 27 5 20 13Z M3 12h5l2-3 3 6 2-3h6'),
  crest('M12 2 21 7v10l-9 5-9-5V7Z M3 7l9 15 9-15ZM3 17l9-15 9 15Z'),
  skills('M3 6l2 2 3-4m3 2h10M3 12l2 2 3-4m3 2h10M3 18l2 2 3-4m3 2h10'),
  sword('M3 21 19 5M14 4l7-1-1 7L9 18l-3-3Z M3 13l8 8'),
  book('M12 6Q6 2 2 5v15q5-3 10 0 5-3 10 0V5q-5-3-10 1v14M6 9l2 1m8 0 2-1'),
  bag('M4 8q0-4 8-4t8 4v13H4ZM9 4V2h6v2M4 12h16M9 10v5h6v-5'),
  star('M12 2l3 7 7 3-7 3-3 7-3-7-7-3 7-3Z'),
  mask('M3 4q9 4 18 0v7q0 7-9 11-9-4-9-11ZM7 10l2 1m6 0 2-1M9 15q3 3 6 0'),
  map('M4 4l6-2 5 3 6-2v17l-6 2-5-3-6 2ZM10 2v17m5-14v17'),
  d20(
    'M12 1 22 6.5V17.5L12 23 2 17.5V6.5Z M12 6 18 16H6Z M12 1V6 M2 6.5 12 6 22 6.5 18 16 22 17.5 M18 16 12 23 6 16 2 17.5 M6 16 2 6.5',
  );

  const PiccoIcon(this._data);
  final String _data;
  static final _paths = <PiccoIcon, Path>{};
  Widget draw(Color color, {double size = 24, bool filled = false}) =>
      CustomPaint(
        size: Size.square(size),
        painter: _IconPainter(
          _paths.putIfAbsent(this, () {
            final builder = _PathBuilder();
            writeSvgPathDataToPath(_data, builder);
            return builder.path;
          }),
          color,
          filled,
        ),
      );
}

class _PathBuilder implements PathProxy {
  final path = Path();
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => path.close();
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.path, this.color, this.filled);
  final Path path;
  final Color color;
  final bool filled;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      path != old.path || color != old.color || filled != old.filled;
}
