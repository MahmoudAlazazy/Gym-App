import 'water_day.dart';

/// The client's water for today. The screen depends on this contract; the HTTP
/// implementation lives in the data layer.
abstract class WaterSource {
  Future<WaterDay> read();
  Future<WaterDay> setCups(int cups);
}
