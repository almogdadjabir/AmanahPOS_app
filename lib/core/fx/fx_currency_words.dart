/// The words the screens use for the pricing currency. USD reads as
/// "dollar"; any other currency uses the server's name.
class FxCurrencyWords {
  const FxCurrencyWords._(
    this.short,
    this.plural,
    this.long,
    this.longPlural,
    this.title,
  );

  /// dollar / الدولار
  final String short;

  /// dollars
  final String plural;

  /// US dollar
  final String long;

  /// US dollars
  final String longPlural;

  /// Dollar
  final String title;

  factory FxCurrencyWords.of({
    required String? code,
    String? nameEn,
    String? nameAr,
    required bool arabic,
  }) {
    final c = (code ?? '').toUpperCase();
    if (arabic) {
      if (c == 'USD' || c.isEmpty) {
        return const FxCurrencyWords._(
          'الدولار',
          'الدولار',
          'دولار أمريكي',
          'الدولار الأمريكي',
          'الدولار',
        );
      }
      final n = (nameAr == null || nameAr.isEmpty) ? (nameEn ?? c) : nameAr;
      return FxCurrencyWords._(n, n, n, n, n);
    }
    if (c == 'USD' || c.isEmpty) {
      return const FxCurrencyWords._(
        'dollar',
        'dollars',
        'US dollar',
        'US dollars',
        'Dollar',
      );
    }
    final n = (nameEn == null || nameEn.isEmpty) ? c : nameEn;
    final lower = n.toLowerCase();
    return FxCurrencyWords._(
      lower,
      '${lower}s',
      n,
      '${n}s',
      n[0].toUpperCase() + n.substring(1),
    );
  }
}
