import 'dart:math';

final Random _random = Random.secure();

/// A compact, collision-resistant identifier suitable for local records.
String newId() {
  final timestamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final entropy = _random.nextInt(0x7fffffff).toRadixString(36).padLeft(6, '0');
  return '$timestamp-$entropy';
}
