import 'package:dataguardmx_app/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validador de correo', () {
    test('acepta un correo con alias y espacios alrededor', () {
      const email = '  ana+prueba@example.org ';
      final error = validateEmail(email);
      expect(error, isNull);
    });

    test('detecta un correo ausente o vacío', () {
      for (final email in [null, '', '  ']) {
        final error = validateEmail(email);
        expect(error, 'El correo es obligatorio');
      }
    });

    test('rechaza direcciones incompletas o con espacios internos', () {
      for (final email in [
        'ana@',
        'ana.example.org',
        '@example.org',
        'a b@example.org',
        'ana@example..org',
      ]) {
        final error = validateEmail(email);
        expect(error, 'Ingresa un correo válido');
      }
    });
  });

  group('Indicador de fortaleza', () {
    test('clasifica una contraseña corta o vacía en el nivel inicial', () {
      const passwords = ['', 'abc', 'Aa1!'];
      final scores = passwords.map(passwordStrength);
      expect(scores, [0, 0, 0]);
    });

    test('diferencia longitud y variedad de caracteres', () {
      const passwords = ['abcdefghij', 'Abcdefghij', 'Abcdefghij1!'];
      final scores = passwords.map(passwordStrength);
      expect(scores, [1, 2, 3]);
    });
  });
}
