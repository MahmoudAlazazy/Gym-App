/// Numbers on the wire.
///
/// The API sends Postgres `numeric` columns as JSON strings ("82.0") and
/// integer columns as JSON numbers, so a field can arrive either way. Every
/// numeric field read from the API goes through these two functions instead of
/// a bare cast: one place that knows both shapes, and no screen that dies on a
/// weight the database stores as a decimal.
double? jsonDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

int? jsonInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final text = value.trim();
    return int.tryParse(text) ?? double.tryParse(text)?.toInt();
  }
  return null;
}
