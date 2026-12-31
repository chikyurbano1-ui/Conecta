/// Deja el teléfono en formato internacional. Un celular chileno de 9 dígitos
/// recibe el prefijo +56. Devuelve null si no es válido.
String? normalizePhone(String input) {
  var phone = input.replaceAll(RegExp(r'[\s\-()]'), '');
  if (RegExp(r'^9[0-9]{8}$').hasMatch(phone)) phone = '+56$phone';
  return RegExp(r'^\+[0-9]{8,15}$').hasMatch(phone) ? phone : null;
}

String? validateEmail(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
        ? null
        : 'Escribe un correo válido';

String? validateName(String? v) =>
    (v ?? '').trim().length >= 3 ? null : 'Escribe tu nombre';

String? validatePhone(String? v) =>
    normalizePhone(v ?? '') != null ? null : 'Ejemplo: 9 1234 5678';

String? validatePassword(String? v) =>
    (v ?? '').length >= 8 ? null : 'Mínimo 8 caracteres';

String? validateUsername(String? v) =>
    RegExp(r'^[a-z0-9._]{3,20}$').hasMatch((v ?? '').trim().toLowerCase())
        ? null
        : '3 a 20 letras o números, sin espacios';
