extension FuzzyMatchExtension on String {
  /// Robust fuzzy matching that ignores spaces and punctuation in the [query].
  ///
  /// Example: If [query] is "flash lite", it will match "Flash-Lite",
  /// "flashlite", or "flash lite" because all spaces/punctuation in the
  /// query are removed, treating it as the sequence "flashlite".
  bool fuzzyMatch(String query) {
    // Remove all non-alphanumeric characters from the query
    final q = query.replaceAll(RegExp(r'[\W_]+'), '').toLowerCase();
    if (q.isEmpty) return true;

    int qi = 0;
    final t = toLowerCase();
    for (int i = 0; i < t.length && qi < q.length; i++) {
      if (t[i] == q[qi]) qi++;
    }
    return qi == q.length;
  }
}
