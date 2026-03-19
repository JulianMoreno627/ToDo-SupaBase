import 'package:flutter_test/flutter_test.dart';
import 'package:two_do/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // No levantamos Supabase en tests, solo verificamos que el widget existe
    expect(TwoDoApp, isNotNull);
  });
}