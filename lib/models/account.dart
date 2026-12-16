/// The signed-in user. Only what the app needs: an ID and the email address.
class AppUser {
  const AppUser({required this.id, required this.email});

  final String id;
  final String email;
}

/// Checks the sign-in form before anything is sent. Returns an error
/// message, or null when the value is fine.
String? validateEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter your email address.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
    return 'This is not an email address.';
  }
  return null;
}

const minPasswordLength = 8;

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Enter a password.';
  if (v.length < minPasswordLength) {
    return 'Use at least $minPasswordLength characters.';
  }
  return null;
}
