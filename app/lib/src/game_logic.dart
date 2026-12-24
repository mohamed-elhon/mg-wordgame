import 'l10n.dart';

const int kWordLength = 5;
const int kMaxAttempts = 6;
const String kAppName = 'Kalimat | كلمات';

/// أول [kFixedPrefix] حروف من الكلمة مثبتة من البداية (اللعبة أسهل).
const int kFixedPrefix = 3;

/// أقصى عدد تلميحات في الجولة الواحدة.
const int kMaxHints = 3;

enum LetterStatus { correct, present, absent, unknown }

/// صفوف الكيبورد العربي على الشاشة (كل حرف بعد التطبيع بتاع normalizeArabic).
const List<List<String>> kKeyboardRows = [
  ['ض', 'ص', 'ث', 'ق', 'ف', 'غ', 'ع', 'ه', 'خ', 'ح', 'ج', 'د'],
  ['ش', 'س', 'ي', 'ب', 'ل', 'ا', 'ت', 'ن', 'م', 'ك', 'ط'],
  ['ظ', 'ز', 'و', 'ة', 'ر', 'ذ', 'ء', 'ى', 'أ', 'إ'],
];

/// صفوف كيبورد الحروف اللاتينية.
const List<List<String>> kEnglishKeyboardRows = [
  ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
  ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
  ['Z', 'X', 'C', 'V', 'B', 'N', 'M'],
];

List<List<String>> keyboardRowsFor(AppLanguage lang) =>
    lang == AppLanguage.ar ? kKeyboardRows : kEnglishKeyboardRows;

/// توحيد شكل الحروف العربية علشان المقارنة (همزات، تاء مربوطة، ألف مقصورة، تشكيل).
/// لا يدمج حروفًا مختلفة عشوائيًا: بس صور الهمزة القياسية والتاء المربوطة والألف المقصورة.
String normalizeArabic(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    if ((rune >= 0x064B && rune <= 0x0652) ||
        rune == 0x0640 ||
        rune == 0x0670 ||
        rune == 0x0653 ||
        rune == 0x0654 ||
        rune == 0x0655) {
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

/// تطبيع حسب اللغة: العربي زي فوق، والإنجليزي حروف كبيرة بدون فراغات.
String normalizeWord(AppLanguage lang, String input) {
  if (lang == AppLanguage.en) {
    return input.trim().toUpperCase();
  }
  return normalizeArabic(input.trim());
}

bool isWordShapeNormalized(AppLanguage lang, String normalized) {
  if (normalized.length != kWordLength) return false;
  if (lang == AppLanguage.en) {
    return RegExp(r'^[A-Z]{5}$').hasMatch(normalized);
  }
  return normalized.runes.every((r) => r >= 0x0621 && r <= 0x064A);
}

bool isWordShape(AppLanguage lang, String value) =>
    isWordShapeNormalized(lang, normalizeWord(lang, value));

bool isArabicWordShape(String value) {
  final norm = normalizeArabic(value.trim());
  if (norm.length != kWordLength) return false;
  return norm.runes.every((r) => r >= 0x0621 && r <= 0x064A);
}

/// عدد الحروف المثبتة بعد استخدام [hintsUsed] تلميح.
int lockedCountFor(int hintsUsed) {
  final count = kFixedPrefix + hintsUsed;
  return count.clamp(0, kWordLength).toInt();
}

/// أول [lockedCount] حرف من الكلمة بعد التطبيع (نسخة عربية قديمة).
String fixedPrefixOf(String answer, int lockedCount) {
  final norm = normalizeArabic(answer);
  final count = lockedCount.clamp(0, norm.length).toInt();
  return norm.substring(0, count);
}

String lockedPrefixFor(AppLanguage lang, String answer, int lockedCount) {
  final norm = normalizeWord(lang, answer);
  final count = lockedCount.clamp(0, norm.length).toInt();
  return norm.substring(0, count);
}

/// الكلمة الكاملة اللي هتتفحص: الحروف المثبتة + الحروف اللي اللاعب كتبها.
String composeGuess({
  required String answer,
  required String typed,
  required int lockedCount,
}) {
  final prefix = fixedPrefixOf(answer, lockedCount);
  final suffix = normalizeArabic(typed);
  final maxTyped = kWordLength - prefix.length;
  final trimmed = suffix.length > maxTyped ? suffix.substring(0, maxTyped) : suffix;
  return '$prefix$trimmed';
}

String composeWordGuess({
  required AppLanguage lang,
  required String answer,
  required String typed,
  required int lockedCount,
}) {
  final prefix = lockedPrefixFor(lang, answer, lockedCount);
  final suffix = normalizeWord(lang, typed);
  final maxTyped = kWordLength - prefix.length;
  final trimmed = suffix.length > maxTyped ? suffix.substring(0, maxTyped) : suffix;
  return '$prefix$trimmed';
}

/// نتيجة تخمين على كلمتين مطبّعتين بالفعل: أخضر أصح مكان، أصفر موجود في مكان تاني، رمادي مش موجود.
/// بتتعامل صح مع تكرار الحروف: كل نسخة من الحرف في الإجابة بتتحسب مرة واحدة بس.
List<LetterStatus> evaluateNormalized(String answer, String guess, {int lockedCount = 0}) {
  final a = answer.split('');
  final g = guess.split('');
  if (a.length != g.length) {
    return List<LetterStatus>.filled(g.length, LetterStatus.absent);
  }
  final result = List<LetterStatus>.filled(a.length, LetterStatus.absent);
  final remaining = <String, int>{};
  final lock = lockedCount.clamp(0, a.length).toInt();
  for (var i = 0; i < a.length; i++) {
    if (i < lock) {
      result[i] = LetterStatus.correct;
      continue;
    }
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

/// نتيجة تخمين عربي (نسخة قديمة).
List<LetterStatus> evaluateGuess(String answer, String guess, {int lockedCount = 0}) =>
    evaluateNormalized(normalizeArabic(answer), normalizeArabic(guess), lockedCount: lockedCount);

List<LetterStatus> evaluateWord(AppLanguage lang, String answer, String guess, {int lockedCount = 0}) =>
    evaluateNormalized(normalizeWord(lang, answer), normalizeWord(lang, guess), lockedCount: lockedCount);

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
  int maxAttempts = kMaxAttempts,
  String? title,
  AppLanguage lang = AppLanguage.ar,
}) {
  final buffer = StringBuffer();
  final head = title ?? '$kAppName #$puzzleNumber';
  buffer.writeln('$head ${won ? '${guesses.length}/$maxAttempts' : 'X/$maxAttempts'}');
  for (final g in guesses) {
    final statuses = evaluateWord(lang, answer, g);
    buffer.writeln(statuses.map((s) => kStatusEmoji[s] ?? '⬜').join());
  }
  return buffer.toString().trim();
}

String buildSummaryShareText({
  required String modeLabel,
  required int score,
  required String scoreLabel,
  String? extra,
}) {
  final buffer = StringBuffer();
  buffer.writeln('$kAppName — $modeLabel');
  buffer.writeln('$scoreLabel: $score');
  if (extra != null && extra.isNotEmpty) {
    buffer.writeln(extra);
  }
  return buffer.toString().trim();
}
