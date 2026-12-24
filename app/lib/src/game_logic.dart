const int kWordLength = 5;
const int kMaxAttempts = 6;
const String kAppName = 'كلمة اليوم';

enum LetterStatus { correct, present, absent, unknown }

/// صفوف الكيبورد العربي على الشاشة (كل حرف بعد التطبيع بتاع normalizeArabic).
const List<List<String>> kKeyboardRows = [
  ['ض', 'ص', 'ث', 'ق', 'ف', 'غ', 'ع', 'ه', 'خ', 'ح', 'ج', 'د'],
  ['ش', 'س', 'ي', 'ب', 'ل', 'ا', 'ت', 'ن', 'م', 'ك', 'ط'],
  ['ظ', 'ز', 'و', 'ة', 'ر', 'ذ', 'ء', 'ى', 'أ', 'إ'],
];

/// توحيد شكل الحروف العربية علشان المقارنة (همزات، تاء مربوطة، ألف مقصورة، تشكيل).
String normalizeArabic(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    if ((rune >= 0x064B && rune <= 0x0652) || rune == 0x0640 || rune == 0x0670 || rune == 0x0653 || rune == 0x0654 || rune == 0x0655) {
      continue;
    }
    final ch = String.fromCharCode(rune);
    switch (ch) {
      case 'أ':
      case 'إ':
      case 'آ':
      case 'ٱ':
        out.write('ا');
        break;
      case 'ى':
        out.write('ي');
        break;
      case 'ة':
        out.write('ه');
        break;
      case 'ؤ':
        out.write('و');
        break;
      case 'ئ':
        out.write('ي');
        break;
      default:
        out.write(ch);
    }
  }
  return out.toString();
}

bool isArabicWordShape(String value) {
  final norm = normalizeArabic(value.trim());
  if (norm.length != kWordLength) return false;
  return norm.runes.every((r) => r >= 0x0621 && r <= 0x064A);
}

/// نتيجة تخمين واحد: أخضر أصح مكان، أصفر موجود في مكان تاني، رمادي مش موجود.
List<LetterStatus> evaluateGuess(String answer, String guess) {
  final a = normalizeArabic(answer).split('');
  final g = normalizeArabic(guess).split('');
  if (a.length != g.length) {
    return List<LetterStatus>.filled(g.length, LetterStatus.absent);
  }
  final result = List<LetterStatus>.filled(a.length, LetterStatus.absent);
  final remaining = <String, int>{};
  for (var i = 0; i < a.length; i++) {
    if (g[i] == a[i]) {
      result[i] = LetterStatus.correct;
    } else {
      remaining[a[i]] = (remaining[a[i]] ?? 0) + 1;
    }
  }
  for (var i = 0; i < g.length; i++) {
    if (result[i] == LetterStatus.correct) continue;
    final count = remaining[g[i]] ?? 0;
    if (count > 0) {
      result[i] = LetterStatus.present;
      remaining[g[i]] = count - 1;
    }
  }
  return result;
}

String dateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String previousDayKey(String dayKey) {
  final parts = dayKey.split('-');
  if (parts.length != 3) return dayKey;
  final y = int.tryParse(parts[0]) ?? 2026;
  final m = int.tryParse(parts[1]) ?? 1;
  final d = int.tryParse(parts[2]) ?? 1;
  return dateKey(DateTime(y, m, d - 1));
}

int puzzleNumberFor(DateTime date) {
  final start = DateTime.utc(2026, 1, 1);
  final days = DateTime.utc(date.year, date.month, date.day).difference(start).inDays;
  return days + 1;
}

const Map<LetterStatus, String> kStatusEmoji = {
  LetterStatus.correct: '🟩',
  LetterStatus.present: '🟨',
  LetterStatus.absent: '⬜',
  LetterStatus.unknown: '⬜',
};

String buildShareText({
  required int puzzleNumber,
  required List<String> guesses,
  required String answer,
  required bool won,
}) {
  final buffer = StringBuffer();
  buffer.writeln('$kAppName #$puzzleNumber ${won ? '${guesses.length}/$kMaxAttempts' : 'X/$kMaxAttempts'}');
  for (final g in guesses) {
    final statuses = evaluateGuess(answer, g);
    buffer.writeln(statuses.map((s) => kStatusEmoji[s] ?? '⬜').join());
  }
  return buffer.toString().trim();
}
