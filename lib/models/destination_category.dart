enum DestinationCategory {
  beach('beach', 'Beach'),
  mountain('mountain', 'Mountain'),
  city('city', 'City'),
  culture('culture', 'Culture'),
  adventure('adventure', 'Adventure'),
  desert('desert', 'Desert');

  const DestinationCategory(this.value, this.label);

  /// The string stored in Firestore (and checked by the Security Rules).
  final String value;
  final String label;

  static DestinationCategory? tryParse(String? v) {
    for (final c in values) {
      if (c.value == v) return c;
    }
    return null;
  }

  static String labelOf(String v) => tryParse(v)?.label ?? v;
}