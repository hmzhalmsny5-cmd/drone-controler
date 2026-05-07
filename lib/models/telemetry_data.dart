class TelemetryData {
  final double altitude;
  final double speed;
  final double batteryLevel;
  final String mode;
  final bool isArmed;

  TelemetryData({
    required this.altitude,
    required this.speed,
    required this.batteryLevel,
    required this.mode,
    required this.isArmed,
  });

  /// Parse telemetry data from CSV format: TELEM,<altitude>,<speed>,<battery>
  /// Example: "TELEM,15.5,8.2,75"
  factory TelemetryData.fromString(String data) {
    try {
      // Remove "TELEM," prefix and split by comma
      if (!data.startsWith('TELEM,')) {
        throw FormatException('Invalid telemetry format: $data');
      }

      final parts = data.substring(6).split(','); // Remove "TELEM,"
      if (parts.length < 3) {
        throw FormatException('Insufficient telemetry data: $data');
      }

      final altitude = double.parse(parts[0].trim());
      final speed = double.parse(parts[1].trim());
      final battery = double.parse(parts[2].trim());

      String mode;
      bool isArmed;

      // Check if we have extended data (Simulation/New Protocol)
      if (parts.length >= 5) {
        mode = parts[3].trim();
        // 1 = ARMED, 0 = DISARMED
        isArmed = parts[4].trim() == '1';
      } else {
        // Legacy/Basic: Determine mode and armed status based on altitude
        isArmed = altitude > 0.0;
        mode = isArmed ? 'STABILIZE' : 'DISARMED';
      }

      return TelemetryData(
        altitude: altitude,
        speed: speed,
        batteryLevel: battery,
        mode: mode,
        isArmed: isArmed,
      );
    } catch (e) {
      throw FormatException('Failed to parse telemetry: $e');
    }
  }

  /// Create a default/initial telemetry data
  factory TelemetryData.initial() {
    return TelemetryData(
      altitude: 0.0,
      speed: 0.0,
      batteryLevel: 100.0,
      mode: 'DISARMED',
      isArmed: false,
    );
  }

  @override
  String toString() {
    return 'TelemetryData(alt: $altitude, spd: $speed, bat: $batteryLevel, mode: $mode)';
  }
}
