import 'package:dataguardmx_app/core/config/app_theme.dart';
import 'package:dataguardmx_app/core/network/api_service.dart';
import 'package:dataguardmx_app/presentation/viewmodels/auth_viewmodel.dart';
import 'package:dataguardmx_app/presentation/views/login_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('La bandera cambia el indicador sin reiniciar la pantalla', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthViewModel(api: ApiService()),
        child: MaterialApp(theme: AppTheme.darkTheme, home: const LoginView()),
      ),
    );

    final password = find.widgetWithText(TextFormField, 'Contraseña');
    final toggle = find.widgetWithText(
      SwitchListTile,
      'Indicador de fortaleza',
    );
    final meter = find.textContaining('Fortaleza:');

    await tester.enterText(password, 'abc');
    expect(meter, findsNothing);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Fortaleza: Muy débil'), findsOneWidget);

    await tester.enterText(password, 'Abcdefghij1!');
    await tester.pumpAndSettle();
    expect(find.text('Fortaleza: Fuerte'), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(meter, findsNothing);
  });
}
