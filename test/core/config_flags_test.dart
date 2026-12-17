import 'package:chess_paws/core/config/flags.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the playground only exists in debug builds (P1)', () {
    expect(kShowPlayground, kDebugMode);
  });
}
