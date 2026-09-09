/// UTC instants in storage; WIB calendar fields only at presentation boundaries.
class ReportTime {
  static DateTime parse(String value) {
    // Legacy timestamps without an offset were entered as WIB wall time.
    final hasOffset =
        RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false).hasMatch(value);
    final timestamp = value.length == 10 ? '${value}T00:00:00' : value;
    return DateTime.parse(hasOffset ? timestamp : '$timestamp+07:00').toUtc();
  }

  /// Display-only calendar fields. Never serialize this shifted value.
  /// For date display purposes, we want to show the calendar date in WIB.
  static DateTime wib(DateTime instant) {
    final utcTime = instant.toUtc();
    final wibTime = utcTime.add(const Duration(hours: 7));
    return wibTime;
  }
  
  /// Get the calendar date in WIB for display purposes only.
  /// Simply apply WIB conversion and extract date component.
  static DateTime wibDateOnly(DateTime instant) {
    final wibTime = wib(instant);
    return DateTime(wibTime.year, wibTime.month, wibTime.day);
  }

  /// A date picker returns calendar fields, not an instant in the device zone.
  /// Simply store the date as UTC at midnight (don't do WIB conversion here).
  static DateTime pickedDateUtc(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day, 0, 0, 0);
  }
}
