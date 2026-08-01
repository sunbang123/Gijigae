import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/admin/admin_demo_access.dart';

void main() {
  test('debug enables the demo without a release flag', () {
    expect(
      AdminDemoAccess.enabledFor(debugMode: true, releaseFlag: false),
      isTrue,
    );
  });

  test('non-debug builds require the explicit admin demo flag', () {
    expect(
      AdminDemoAccess.enabledFor(debugMode: false, releaseFlag: false),
      isFalse,
    );
    expect(
      AdminDemoAccess.enabledFor(debugMode: false, releaseFlag: true),
      isTrue,
    );
  });
}
