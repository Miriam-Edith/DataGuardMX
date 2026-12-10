final _emailPattern = RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$');

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'El correo es obligatorio';
  return _emailPattern.hasMatch(email) ? null : 'Ingresa un correo válido';
}

int passwordStrength(String password) {
  if (password.length < 10) return 0;

  final hasLowercase = RegExp('[a-z]').hasMatch(password);
  final hasUppercase = RegExp('[A-Z]').hasMatch(password);
  final hasDigit = RegExp('[0-9]').hasMatch(password);
  final hasSymbol = RegExp(r'[^a-zA-Z0-9\s]').hasMatch(password);

  if (hasLowercase && hasUppercase && hasDigit && hasSymbol) return 3;
  if ((hasLowercase && hasUppercase) || hasDigit || hasSymbol) return 2;
  return 1;
}
