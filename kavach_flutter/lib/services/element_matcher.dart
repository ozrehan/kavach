/// Fuzzy element matching over the perceived accessibility tree.
/// The agent taps only an element it actually perceived, at that
/// element's exact bounds centre — never blind coordinates.
class ScreenElement {
  final String text;
  final String desc;
  final bool clickable;
  final bool editable;
  final bool password;
  final int x;
  final int y;
  final int left;
  final int top;
  final int right;
  final int bottom;
  const ScreenElement({
    required this.text,
    this.desc = '',
    required this.clickable,
    required this.editable,
    required this.password,
    required this.x,
    required this.y,
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  factory ScreenElement.fromMap(Map<String, Object?> m) => ScreenElement(
    text: '${m['text'] ?? ''}',
    desc: '${m['desc'] ?? ''}',
    clickable: m['clickable'] == true,
    editable: m['editable'] == true,
    password: m['password'] == true,
    x: m['x'] is int ? m['x'] as int : 0,
    y: m['y'] is int ? m['y'] as int : 0,
    left: m['left'] is int ? m['left'] as int : 0,
    top: m['top'] is int ? m['top'] as int : 0,
    right: m['right'] is int ? m['right'] as int : 0,
    bottom: m['bottom'] is int ? m['bottom'] as int : 0,
  );

  String get label => text.trim().isNotEmpty ? text.trim() : desc.trim();

  /// One line for the planner: label | kind | bounds centre.
  String describe() {
    final kind = password
        ? 'password'
        : editable
        ? 'editable'
        : clickable
        ? 'clickable'
        : 'text';
    return '$label | $kind | $x,$y [$left,$top,$right,$bottom]';
  }
}

String normalizeLabel(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097F\u0C00-\u0C7F ]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

const _synonyms = <String, List<String>>{
  'send': ['send', 'bhejo', 'bhej do'],
  'bhejo': ['send', 'bhejo'],
  'khojo': ['search', 'khojo'],
  'search': ['search', 'khojo', 'dhundho'],
  'message': ['message', 'type a message', 'type message', 'sandesh'],
  'back': ['back', 'navigate up', 'peeche'],
  'call': ['call', 'voice call', 'phone'],
  'settings': ['settings', 'setting'],
  'wifi': ['wi-fi', 'wifi', 'wi fi'],
  'wi-fi': ['wi-fi', 'wifi', 'wi fi'],
};

int _levenshtein(String a, String b) {
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Score 0..100 for [query] against one element label.
int matchScore(String query, String label) {
  final q = normalizeLabel(query);
  final l = normalizeLabel(label);
  if (q.isEmpty || l.isEmpty) return 0;
  final wanted = _synonyms[q] ?? [q];
  var best = 0;
  for (final w in wanted) {
    final nw = normalizeLabel(w);
    final score = l == nw
        ? 100
        : l.startsWith(nw)
        ? 80
        : l.contains(nw)
        ? 60
        : nw.contains(l) && l.length >= 3
        ? 50
        : _levenshtein(nw, l) <= 2 && nw.length >= 4
        ? 45
        : 0;
    if (score > best) best = score;
  }
  return best;
}

/// Best perceived element for [query], or null below confidence.
/// Clickable/editable elements win ties; password fields never match.
ScreenElement? bestElement(String query, List<ScreenElement> elements) {
  ScreenElement? best;
  var bestScore = 39; // minimum confidence to tap
  for (final e in elements) {
    if (e.password || e.label.isEmpty) continue;
    var score = matchScore(query, e.label);
    if (e.clickable || e.editable) score += 10;
    if (score > bestScore) {
      bestScore = score;
      best = e;
    }
  }
  return best;
}
