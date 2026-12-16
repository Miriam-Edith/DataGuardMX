import 'package:dataguardmx_app/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('passwordStrength', () {
    test('PA-01: nueve caracteres variados dan 0', () {
      // ARRANGE
      const password = 'Abcdef1!x';

      // ACT
      final score = passwordStrength(password);

      // ASSERT
      expect(score, 0);
    });

    test('PA-02: diez letras minusculas dan 1', () {
      // ARRANGE
      const password = 'abcdefghij';

      // ACT
      final score = passwordStrength(password);

      // ASSERT
      expect(score, 1);
    });

    test('PA-03: diez caracteres con minusculas y un digito dan 2', () {
      // ARRANGE
      const password = 'abcdefghi1';

      // ACT
      final score = passwordStrength(password);

      // ASSERT
      expect(score, 2);
    });

    test('PA-04: un espacio no cuenta como simbolo y da 2', () {
      // ARRANGE
      const password = 'Abcdefg1 x';

      // ACT
      final score = passwordStrength(password);

      // ASSERT
      expect(score, 2);
    });

    test('PA-05: las cuatro clases en diez caracteres dan 3', () {
      // ARRANGE
      const password = 'Abcdefg1!x';

      // ACT
      final score = passwordStrength(password);

      // ASSERT
      expect(score, 3);
    });
  });
}
