/// Dates without a time ("due date") are stored as `yyyy-MM-dd`, a format
/// that sorts and compares correctly as plain text in SQL.
String toDbDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime fromDbDate(String text) => DateTime.parse(text);
