/// Small collection of form validators. All return `null` on success and an
/// error message on failure so they plug directly into `TextFormField.validator`.
class Validators {
  const Validators._();

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required.';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required.';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value.trim())) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required.';
    if (value.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  static String? taskTitle(String? value) {
    final err = required(value, field: 'Task title');
    if (err != null) return err;
    if (value!.trim().length > 120) return 'Title is too long (max 120).';
    return null;
  }
}
