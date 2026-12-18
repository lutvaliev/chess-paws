import 'dart:ui';

final _token = RegExp(
  r'[MmLlHhVvCcSsQqTtZz]|-?(?:\d+\.?\d*|\.\d+)',
);

/// Parses SVG path data into a [Path], so vector art can be painted without
/// an SVG package. Supports M, L, H, V, C, S, Q, T and Z in both absolute and
/// relative form; throws [FormatException] on anything else.
Path parseSvgPath(String data) {
  final leftover = data.replaceAll(_token, '').replaceAll(RegExp(r'[\s,]'), '');
  if (leftover.isNotEmpty) {
    throw FormatException('Unsupported SVG path data: "$leftover"');
  }
  final tokens = [for (final m in _token.allMatches(data)) m[0]!];
  final path = Path();
  var i = 0;
  var at = Offset.zero;
  var start = Offset.zero;
  var command = '';
  // End control point of the last C or S: S mirrors it.
  Offset? control;
  // The same for Q and T.
  Offset? quadControl;

  double number() {
    if (i >= tokens.length) {
      throw const FormatException('SVG path data ends too early');
    }
    return double.parse(tokens[i++]);
  }

  while (i < tokens.length) {
    if (RegExp('[A-Za-z]').hasMatch(tokens[i])) {
      command = tokens[i++];
    } else if (command.isEmpty || command == 'Z' || command == 'z') {
      throw const FormatException('SVG path data: number without a command');
    }
    final base = command == command.toLowerCase() ? at : Offset.zero;
    Offset point() {
      final x = number();
      return base + Offset(x, number());
    }

    final mirrored = control == null ? at : at * 2 - control;
    control = null;
    final mirroredQuad = quadControl == null ? at : at * 2 - quadControl;
    quadControl = null;
    switch (command) {
      case 'M' || 'm':
        at = start = point();
        path.moveTo(at.dx, at.dy);
        // Further pairs after a move are lines.
        command = command == 'm' ? 'l' : 'L';
      case 'L' || 'l':
        at = point();
        path.lineTo(at.dx, at.dy);
      case 'H' || 'h':
        at = Offset(base.dx + number(), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V' || 'v':
        at = Offset(at.dx, base.dy + number());
        path.lineTo(at.dx, at.dy);
      case 'C' || 'c':
        final a = point();
        final b = point();
        at = point();
        control = b;
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, at.dx, at.dy);
      case 'S' || 's':
        final b = point();
        at = point();
        control = b;
        path.cubicTo(mirrored.dx, mirrored.dy, b.dx, b.dy, at.dx, at.dy);
      case 'Q' || 'q':
        final a = point();
        at = point();
        quadControl = a;
        path.quadraticBezierTo(a.dx, a.dy, at.dx, at.dy);
      case 'T' || 't':
        at = point();
        quadControl = mirroredQuad;
        path.quadraticBezierTo(
          mirroredQuad.dx,
          mirroredQuad.dy,
          at.dx,
          at.dy,
        );
      case 'Z' || 'z':
        path.close();
        at = start;
    }
  }
  return path;
}
