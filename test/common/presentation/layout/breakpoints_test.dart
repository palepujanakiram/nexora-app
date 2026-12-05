import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/presentation/layout/breakpoints.dart';

void main() {
  test('wide breakpoint matches the Stitch tablet / web shell', () {
    expect(AppBreakpoints.wide, 768);
  });
}
