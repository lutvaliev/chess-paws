import 'package:chess_paws/core/utils/svg_path.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('absolute and relative commands, compact numbers', () {
    expect(
      parseSvgPath('M10 10H30V40L10 40Z').getBounds(),
      const Rect.fromLTRB(10, 10, 30, 40),
    );
    expect(
      parseSvgPath('m10,10 20 0v30h-20z').getBounds(),
      const Rect.fromLTRB(10, 10, 30, 40),
    );
    expect(
      parseSvgPath('M0 0l1.5.5-3-2').getBounds(),
      const Rect.fromLTRB(-1.5, -1.5, 1.5, .5),
    );
  });

  test('a relative move after Z starts from the closed point', () {
    final bounds = parseSvgPath('M10 10h10v10zm20 0h5v1').getBounds();
    expect(bounds, const Rect.fromLTRB(10, 10, 35, 20));
  });

  test('T mirrors the control point of Q', () {
    expect(
      parseSvgPath('M0 0q5 10 10 0t10 0').getBounds(),
      parseSvgPath('M0 0Q5 10 10 0Q15-10 20 0').getBounds(),
    );
  });

  test('a smooth curve mirrors the previous control point', () {
    expect(
      parseSvgPath('M0 0c0 10 10 10 10 0s10-10 10 0').getBounds(),
      parseSvgPath('M0 0C0 10 10 10 10 0C10-10 20-10 20 0').getBounds(),
    );
  });

  test('rejects what it cannot draw', () {
    expect(() => parseSvgPath('M0 0A5 5 0 0 1 9 9'), throwsFormatException);
    expect(() => parseSvgPath('M0 0L5'), throwsFormatException);
    expect(() => parseSvgPath('5 5'), throwsFormatException);
  });
}
