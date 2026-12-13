import 'translations.dart';

/// Datas escritas em português ou em inglês, conforme a língua da app.
class DateFormatter {
  DateFormatter._();

  static const List<String> _weekdays = [
    'Segunda',
    'Terça',
    'Quarta',
    'Quinta',
    'Sexta',
    'Sábado',
    'Domingo',
  ];

  static const List<String> _months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  static const List<String> _englishWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _englishMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String _weekdayName(DateTime date) {
    final names = AppStrings.isEnglish ? _englishWeekdays : _weekdays;
    return names[date.weekday - 1];
  }

  static String _monthOf(DateTime date) {
    final names = AppStrings.isEnglish ? _englishMonths : _months;
    return names[date.month - 1];
  }

  /// Mês abreviado: "out" em português, "Oct" em inglês.
  static String _shortMonthOf(DateTime date) => _monthOf(date).substring(0, 3);

  /// Exemplo: "Quarta, 28 de outubro" (em inglês, "Wednesday, 28 October").
  static String longDate(DateTime date) =>
      '${_weekdayName(date)}, ${dayOfMonth(date)}';

  /// Exemplo: "2 de novembro" (em inglês, "2 November").
  static String dayOfMonth(DateTime date) {
    if (AppStrings.isEnglish) return '${date.day} ${_monthOf(date)}';
    return '${date.day} de ${_monthOf(date)}';
  }

  /// Exemplo: "novembro".
  static String monthName(DateTime date) => _monthOf(date);

  /// Exemplo: "28 out 2026 · 10:42".
  static String shortDateTime(DateTime date) {
    return '${date.day} ${_shortMonthOf(date)} ${date.year} · ${time(date)}';
  }

  /// Exemplo: "26/11".
  static String shortDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  /// Tempo desde [date], como no mockup: "agora", "15 min", "2 h", "ontem",
  /// "3 dias" ou, mais antigo, "28 out".
  static String timeAgo(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final difference = reference.difference(date);
    if (difference.inMinutes < 1) return tr('agora');
    if (difference.inMinutes < 60) return '${difference.inMinutes} min';
    if (difference.inHours < 24) return '${difference.inHours} h';
    final days = DateTime(reference.year, reference.month, reference.day)
        .difference(DateTime(date.year, date.month, date.day))
        .inDays;
    if (days <= 1) return tr('ontem');
    if (days < 7) return tr('{} dias', [days]);
    return dayMonth(date);
  }

  /// Exemplo: "28 set".
  static String dayMonth(DateTime date) => '${date.day} ${_shortMonthOf(date)}';

  /// Exemplo: "1–31 dez" ou "28 nov – 5 dez".
  static String range(DateTime start, DateTime end) {
    if (start.month == end.month && start.year == end.year) {
      return '${start.day}–${end.day} ${_shortMonthOf(end)}';
    }
    return '${dayMonth(start)} – ${dayMonth(end)}';
  }

  /// Exemplo: "Novembro 2026".
  static String monthYear(DateTime date) {
    final month = _monthOf(date);
    return '${month[0].toUpperCase()}${month.substring(1)} ${date.year}';
  }

  /// Exemplo: "10:42".
  static String time(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static bool isToday(DateTime date) => isSameDay(date, DateTime.now());

  static bool isYesterday(DateTime date) {
    final now = DateTime.now();
    return isSameDay(date, DateTime(now.year, now.month, now.day - 1));
  }

  /// Quando foi uma mensagem ou notificação: a hora se foi hoje, "Ontem", ou a data.
  /// O texto "Ontem" é traduzido pelo AppText que o mostra.
  static String when(DateTime date) {
    if (isToday(date)) return time(date);
    if (isYesterday(date)) return 'Ontem';
    return shortDate(date);
  }
}
