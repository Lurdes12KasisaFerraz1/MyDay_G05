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

  /// Exemplo: "Quarta, 28 de outubro".
  static String longDate(DateTime date) {
    return '${_weekdays[date.weekday - 1]}, ${date.day} de ${_months[date.month - 1]}';
  }

  /// Exemplo: "2 de novembro".
  static String dayOfMonth(DateTime date) => '${date.day} de ${_months[date.month - 1]}';

  /// Exemplo: "novembro".
  static String monthName(DateTime date) => _months[date.month - 1];

  /// Exemplo: "28 out 2026 · 10:42".
  static String shortDateTime(DateTime date) {
    final month = _months[date.month - 1].substring(0, 3);
    return '${date.day} $month ${date.year} · ${time(date)}';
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
    if (difference.inMinutes < 1) return 'agora';
    if (difference.inMinutes < 60) return '${difference.inMinutes} min';
    if (difference.inHours < 24) return '${difference.inHours} h';
    final days = DateTime(reference.year, reference.month, reference.day)
        .difference(DateTime(date.year, date.month, date.day))
        .inDays;
    if (days <= 1) return 'ontem';
    if (days < 7) return '$days dias';
    return dayMonth(date);
  }

  /// Exemplo: "28 set".
  static String dayMonth(DateTime date) => '${date.day} ${_months[date.month - 1].substring(0, 3)}';

  /// Exemplo: "1–31 dez" ou "28 nov – 5 dez".
  static String range(DateTime start, DateTime end) {
    if (start.month == end.month && start.year == end.year) {
      return '${start.day}–${end.day} ${_months[end.month - 1].substring(0, 3)}';
    }
    return '${dayMonth(start)} – ${dayMonth(end)}';
  }

  /// Exemplo: "Novembro 2026".
  static String monthYear(DateTime date) {
    final month = _months[date.month - 1];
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
}
