import 'dart:math';

/// Generates unique ids for records that exist only on this device, until the
/// server assigns its own id to them.
class LocalIdGenerator {
  const LocalIdGenerator._();

  static final Random _random = Random();
  static int _lastMicros = 0;
  static int _sequence = 0;

  /// Returns a new unique id, e.g. `local-1730000000000123-2`.
  static String newId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    if (now == _lastMicros) {
      _sequence += 1;
    } else {
      _lastMicros = now;
      _sequence = 0;
    }
    return 'local-$now-$_sequence-${_random.nextInt(1 << 32)}';
  }
}
