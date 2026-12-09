class DsError implements Exception {
  DsError(this.message);
  final String message;
  @override
  String toString() => message;
}

enum DsTokenType { color, float, string }

class DsColorValue {
  const DsColorValue(this.r, this.g, this.b, this.a);
  final double r, g, b, a;

  int get argb => (_channel(a) << 24) | (_channel(r) << 16) | (_channel(g) << 8) | _channel(b);

  static int _channel(double v) => (v * 255).round().clamp(0, 255);
}

sealed class DsValue {
  const DsValue();
}

class DsLiteral extends DsValue {
  const DsLiteral(this.value);
  final Object value;
}

// An alias keeps its target so emitted code can reference the tier-1 constant
// instead of copying a hex, and keeps `resolved` for validation.
class DsAlias extends DsValue {
  const DsAlias(this.collection, this.path, this.resolved);
  final String collection;
  final String path;
  final DsValue? resolved;
}

class DsToken {
  DsToken({required this.collection, required this.path, required this.type, required this.byMode});
  final String collection;
  final String path;
  final DsTokenType type;
  final Map<String, DsValue> byMode;
}

class DsCollection {
  DsCollection({required this.name, required this.modes, required this.tokens});
  final String name;
  final List<String> modes;
  final List<DsToken> tokens;
}
