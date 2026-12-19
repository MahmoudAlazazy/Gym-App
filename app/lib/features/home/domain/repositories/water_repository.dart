import '../water_day.dart';

/// Today's water, and the count the phone writes back. The screen asks for this;
/// the reader that knows the API is behind it.
abstract interface class WaterRepository {
  Future<WaterDay> read();

  /// Writes the whole count, not a delta.
  Future<WaterDay> setCups(int cups);
}
