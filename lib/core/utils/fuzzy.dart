/// Lightweight typo-tolerant matcher. Scores are in the range 0..1.
double fuzzyScore(String needle, String haystack) {
  final q = needle.trim().toLowerCase();
  final h = haystack.toLowerCase();
  if (q.isEmpty) return 0;
  if (h == q) return 1;
  if (h.startsWith(q)) return 0.95;
  if (h.contains(q)) return 0.85;

  // Token-level prefix matching ("beat ls" → "Beatles").
  final tokens = h.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true));
  for (final token in tokens) {
    if (token.startsWith(q)) return 0.8;
  }

  // Bounded Levenshtein distance against the closest token.
  if (q.length >= 3) {
    final maxDistance = q.length >= 6 ? 3 : 2;
    var best = 1.0;
    for (final token in tokens) {
      if ((token.length - q.length).abs() > maxDistance) continue;
      final distance = levenshtein(q, token, maxDistance: maxDistance);
      if (distance >= 0) {
        final score = 0.7 - distance * 0.1;
        if (score < best) best = score;
      }
    }
    if (best < 1) return best;
  }
  return 0;
}

int levenshtein(String a, String b, {int maxDistance = 2}) {
  if ((a.length - b.length).abs() > maxDistance) return -1;
  var previous = List<int>.generate(b.length + 1, (i) => i);
  var current = List<int>.filled(b.length + 1, 0);
  for (var i = 0; i < a.length; i++) {
    current[0] = i + 1;
    var rowMin = current[0];
    for (var j = 0; j < b.length; j++) {
      final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
      final value = [
        current[j] + 1,
        previous[j + 1] + 1,
        previous[j] + cost,
      ].reduce((x, y) => x < y ? x : y);
      current[j + 1] = value;
      if (value < rowMin) rowMin = value;
    }
    if (rowMin > maxDistance) return -1;
    final swap = previous;
    previous = current;
    current = swap;
  }
  final result = previous[b.length];
  return result <= maxDistance ? result : -1;
}
