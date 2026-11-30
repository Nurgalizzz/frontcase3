/// Русские даты без зависимостей.
class Fmt {
  static const _monthsGen = [
    'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
    'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
  ];
  static const _monthsNom = [
    'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
    'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
  ];
  static const _monthsShort = ['янв', 'фев', 'мар', 'апр', 'мая', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];
  static const weekdaysShort = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  static const _weekdays = ['Понедельник', 'Вторник', 'Среда', 'Четверг', 'Пятница', 'Суббота', 'Воскресенье'];

  static DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static String two(int v) => v.toString().padLeft(2, '0');

  /// 16 декабря
  static String dayMonth(DateTime? d) => d == null ? '—' : '${d.day} ${_monthsGen[d.month - 1]}';

  /// 16 декабря 2026
  static String full(DateTime? d) => d == null ? '—' : '${dayMonth(d)} ${d.year}';

  /// 16 дек 2026
  static String short(DateTime? d) => d == null ? '—' : '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';

  /// Среда, 16 декабря
  static String weekdayFull(DateTime d) => '${_weekdays[d.weekday - 1]}, ${dayMonth(d)}';

  /// Декабрь 2026
  static String monthYear(DateTime d) => '${_monthsNom[d.month - 1]} ${d.year}';

  /// 16–19 декабря
  static String range(DateTime a, DateTime b) {
    if (a.month == b.month && a.year == b.year) return '${a.day}–${b.day} ${_monthsGen[b.month - 1]}';
    return '${dayMonth(a)} – ${dayMonth(b)}';
  }

  static String time(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    return '${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
  }

  static String dateTime(DateTime? d) {
    if (d == null) return '—';
    final l = d.toLocal();
    return '${dayMonth(l)}, ${two(l.hour)}:${two(l.minute)}';
  }

  static String people(int n) {
    final m10 = n % 10, m100 = n % 100;
    final word = (m10 == 1 && m100 != 11)
        ? 'человек'
        : (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14))
            ? 'человека'
            : 'человек';
    return '$n $word';
  }

  static String nights(int n) {
    final m10 = n % 10, m100 = n % 100;
    if (m10 == 1 && m100 != 11) return '$n ночь';
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return '$n ночи';
    return '$n ночей';
  }
}
