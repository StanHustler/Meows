const List<String> _weekdays = [
  '星期一',
  '星期二',
  '星期三',
  '星期四',
  '星期五',
  '星期六',
  '星期日',
];

String _twoDigits(int value) => value.toString().padLeft(2, '0');

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _dayOnly(DateTime time) => DateTime(time.year, time.month, time.day);

/// Relative date label used for grouping the timeline.
String formatDayHeading(DateTime time, {DateTime? now}) {
  final localNow = now ?? DateTime.now();
  final day = _dayOnly(time);
  if (_isSameDay(day, localNow)) {
    return '今天';
  }
  if (_isSameDay(day, _dayOnly(localNow).subtract(const Duration(days: 1)))) {
    return '昨天';
  }
  if (day.year == localNow.year) {
    return '${day.month}月${day.day}日 · ${_weekdays[day.weekday - 1]}';
  }
  return '${day.year}年${day.month}月${day.day}日';
}

/// Compact time shown inside a note.
String formatNoteTime(DateTime time, {DateTime? now}) {
  final localNow = now ?? DateTime.now();
  final localTime = time.toLocal();
  final clock = '${_twoDigits(localTime.hour)}:${_twoDigits(localTime.minute)}';
  if (_isSameDay(localTime, localNow)) {
    return '今天 $clock';
  }
  if (_isSameDay(
    localTime,
    _dayOnly(localNow).subtract(const Duration(days: 1)),
  )) {
    return '昨天 $clock';
  }
  if (localTime.year == localNow.year) {
    return '${localTime.month}月${localTime.day}日 $clock';
  }
  return '${localTime.year}年${localTime.month}月${localTime.day}日 $clock';
}

String formatFullTime(DateTime time) {
  final local = time.toLocal();
  return '${local.year}年${local.month}月${local.day}日 '
      '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

/// Title shown when the timeline is filtered to a single calendar day.
String formatFilterDay(DateTime day, {DateTime? now}) {
  final localNow = now ?? DateTime.now();
  final label = '${day.month}月${day.day}日';
  return day.year == localNow.year ? label : '${day.year}年$label';
}
