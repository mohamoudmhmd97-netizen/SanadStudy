class PhoneUtils {
  static String normalizePhone(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-\.\(\)]'), '');
    if (cleaned.startsWith('00')) {
      return '+${cleaned.substring(2)}';
    }
    if (cleaned.startsWith('+')) {
      return cleaned;
    }
    if (cleaned.startsWith('0')) {
      return '+20${cleaned.substring(1)}';
    }
    if (RegExp(r'^[1-9]\d{7,14}$').hasMatch(cleaned)) {
      return '+$cleaned';
    }
    return cleaned;
  }

  static bool isValidPhone(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-\.\(\)]'), '');
    if (cleaned.isEmpty) return false;
    if (cleaned.startsWith('+')) {
      return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(cleaned);
    }
    if (cleaned.startsWith('00')) {
      return RegExp(r'^00[1-9]\d{7,14}$').hasMatch(cleaned);
    }
    return RegExp(r'^01[0125][0-9]{8}$').hasMatch(cleaned);
  }
}
