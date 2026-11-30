class Validators {
  Validators._(); // not instantiable

  // ---------- Messages ----------
  static const _required = 'This field is required.';
  static const _emailInvalid = 'Enter a valid email address.';
  static const _passwordShort = 'Password must be at least 8 characters.';
  static const _passwordLong = 'Password must be at most 64 characters.';
  static const _passwordLetter = 'Password must contain at least one letter.';
  static const _passwordDigit = 'Password must contain at least one number.';
  static const _passwordMismatch = 'Passwords do not match.';
  static const _nameShort = 'Name must be at least 2 characters.';
  static const _nameLong = 'Name must be at most 50 characters.';
  static const _nameInvalid = 'Name can only contain letters, spaces, hyphens and apostrophes.';
  static const _numberInvalid = 'Enter a valid number.';
  static const _participantsMin = 'There must be at least 1 participant.';
  static const _dateRequired = 'Please select a date.';
  static const _datePast = 'The date cannot be in the past.';
  static const _endBeforeStart = 'The end date must be on or after the start date.';

  // ---------- Generic ----------

  static String? requiredField(String? value) {
    if (value == null || value.trim().isEmpty) return _required;
    return null;
  }

  // ---------- Destination form ----------

  static String? textLength(String? value, {required int min, required int max}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _required;
    if (v.length < min) return 'Must be at least $min characters.';
    if (v.length > max) return 'Must be at most $max characters.';
    return null;
  }

  /// Only https links: Android blocks plain http by default.
  static String? imageUrl(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _required;
    final uri = Uri.tryParse(v);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Enter a valid https:// link to an image.';
    }
    if (v.length > 500) return 'The link is too long (500 characters max).';
    return null;
  }

  /// Accepts "36.8" and "36,8".
  static double? parseDecimal(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  static String? cost(String? value) {
    if ((value ?? '').trim().isEmpty) return _required;
    final n = parseDecimal(value);
    if (n == null) return _numberInvalid;
    if (n < 0) return 'The cost cannot be negative.';
    if (n > 1000000) return 'The cost is too high.';
    return null;
  }

  static String? latitude(String? value) {
    if ((value ?? '').trim().isEmpty) return _required;
    final n = parseDecimal(value);
    if (n == null) return _numberInvalid;
    if (n < -90 || n > 90) return 'Latitude must be between -90 and 90.';
    return null;
  }

  static String? longitude(String? value) {
    if ((value ?? '').trim().isEmpty) return _required;
    final n = parseDecimal(value);
    if (n == null) return _numberInvalid;
    if (n < -180 || n > 180) return 'Longitude must be between -180 and 180.';
    return null;
  }

  // ---------- Name ----------

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _required;
    if (v.length < 2) return _nameShort;
    if (v.length > 50) return _nameLong;
    // \p{L} = any letter in any language (accents, Arabic...), \p{M} = combining marks
    if (!RegExp(r"^[\p{L}\p{M}][\p{L}\p{M}\s'\-]*$", unicode: true).hasMatch(v)) {
      return _nameInvalid;
    }
    return null;
  }

  // ---------- Email ----------

  static final RegExp _emailRegex =
  RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _required;
    if (v.length > 254 || !_emailRegex.hasMatch(v)) return _emailInvalid;
    return null;
  }

  // ---------- Password ----------

  /// For registration and password change: enforces the password rules.
  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return _required;
    if (v.length < 8) return _passwordShort;
    if (v.length > 64) return _passwordLong;
    if (!RegExp(r'\p{L}', unicode: true).hasMatch(v)) return _passwordLetter;
    if (!RegExp(r'\d').hasMatch(v)) return _passwordDigit;
    return null;
  }

  /// For login: only checks that something was typed. The rules must not be
  /// enforced here, otherwise old accounts with a different rule could not sign in.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return _required;
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return _required;
    if (value != original) return _passwordMismatch;
    return null;
  }

  // ---------- Numbers ----------

  /// Positive whole number, optionally capped (used by the reservation form).
  static String? participants(String? value, {int max = 10}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return _required;
    final n = int.tryParse(v);
    if (n == null) return _numberInvalid;
    if (n < 1) return _participantsMin;
    if (n > max) return 'A maximum of $max participants is allowed.';
    return null;
  }

  // ---------- Dates ----------

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// A date that must be today or later (reservation date).
  static String? futureDate(DateTime? value) {
    if (value == null) return _dateRequired;
    if (_dayOnly(value).isBefore(_dayOnly(DateTime.now()))) return _datePast;
    return null;
  }

  /// Trip dates: both required, and the end cannot be before the start.
  static String? tripEndDate(DateTime? start, DateTime? end) {
    if (end == null) return _dateRequired;
    if (start != null && _dayOnly(end).isBefore(_dayOnly(start))) {
      return _endBeforeStart;
    }
    return null;
  }

  static String? tripStartDate(DateTime? start) {
    if (start == null) return _dateRequired;
    return null;
  }
}