import 'package:flutter_test/flutter_test.dart';
import 'package:dataguardmx_app/core/network/api_service.dart';
import 'package:dataguardmx_app/main.dart';

void main() {
  testWidgets('DataGuardApp smoke test (MVVM)', (WidgetTester tester) async {
    await tester.pumpWidget(DataGuardApp(api: ApiService()));
    expect(find.byType(DataGuardApp), findsOneWidget);
  });
}
