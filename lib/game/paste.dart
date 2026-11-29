// PASTE MY LIST: turns a workout plan pasted from a notes app into days of
// exercise ids. Pure logic, no UI. English and Romanian names; see
// [parsePlanText] and [matchExerciseLine].

import 'exercises.dart';

/// One day of a pasted plan: its heading (null if none), the variation ids
/// in order, and the original text of the lines that matched nothing.
class PastedDay {
  const PastedDay({this.title, this.ids = const [], this.unmatched = const []});

  final String? title;
  final List<String> ids;
  final List<String> unmatched;
}

/// Splits [text] into days and matches each exercise line. [fits] says if a
/// variation suits the lifter's gear; it picks a variation when the line
/// names no tool.
List<PastedDay> parsePlanText(String text, {required bool Function(CatalogExercise) fits}) {
  final days = <PastedDay>[];
  String? title;
  var ids = <String>[];
  var unmatched = <String>[];
  var open = false;
  void close() {
    if (open && (ids.isNotEmpty || unmatched.isNotEmpty)) {
      days.add(PastedDay(title: title, ids: ids, unmatched: unmatched));
    }
    title = null;
    ids = [];
    unmatched = [];
    open = false;
  }

  for (final raw in text.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty || !RegExp(r'[A-Za-zÀ-ɏ]').hasMatch(line)) continue;
    final head = _heading(line);
    if (head != null) {
      close();
      title = head;
      open = true;
      continue;
    }
    final id = matchExerciseLine(line, fits: fits);
    open = true;
    if (id != null) {
      ids.add(id);
    } else {
      unmatched.add(line);
    }
  }
  close();
  return days;
}

/// The variation id for one line of a plan, or null when no exercise matches
/// well enough. Deterministic.
String? matchExerciseLine(String line, {required bool Function(CatalogExercise) fits}) {
  final text = _normalize(_stripNoise(line));
  if (text.isEmpty) return null;
  final tokens = text.split(' ');
  // Tool words pick the variation; the rest names the move.
  final tools = {for (final t in tokens) if (_toolWords.contains(t)) t};
  if (tools.contains('smith')) tools.remove('machine');
  var q = [
    for (final t in tokens)
      if (!_toolWords.contains(t) && !_stop.contains(t) && !(t == 'bar' && tools.contains('ez'))) t,
  ];
  if (q.isEmpty) return null;
  final exact = _exact[q.join(' ')];
  if (exact != null) q = exact.split(' ');
  final qs = q.toSet();

  ExerciseGroup? best;
  var bestScore = 0.0;
  for (final g in exerciseCatalog.groups) {
    var score = _score(qs, _nameTokens(g.name));
    for (final v in g.variants) {
      final s = _score(qs, _nameTokens(v.name));
      if (s > score) score = s;
    }
    if (score < _minScore) continue;
    if (best == null ||
        score > bestScore + 1e-9 ||
        (score > bestScore - 1e-9 && (g.rank < best.rank || (g.rank == best.rank && g.key.compareTo(best.key) < 0)))) {
      best = g;
      bestScore = score;
    }
  }
  if (best == null) return null;

  var pool = best.variants.toList();
  if (tools.isNotEmpty) {
    final hit = pool.where((v) => tools.every((t) => _toolFits(t, v))).toList();
    if (hit.isNotEmpty) pool = hit;
  } else {
    final ok = pool.where(fits).toList();
    if (ok.isNotEmpty) pool = ok;
  }
  int overlap(CatalogExercise v) => _tokens(v.name).where(qs.contains).toSet().length;
  int extras(CatalogExercise v) => _tokens(v.name)
      .where((t) => !qs.contains(t) && !_toolWords.contains(t) && !_looseWords.contains(t) && !_stop.contains(t))
      .length;
  int pref(CatalogExercise v) {
    final i = _equipOrder.indexOf(v.equipment);
    return i < 0 ? _equipOrder.length : i;
  }

  pool.sort((a, b) {
    var c = overlap(b) - overlap(a);
    if (c != 0) return c;
    c = extras(a) - extras(b);
    if (c != 0) return c;
    c = pref(a) - pref(b);
    if (c != 0) return c;
    c = a.name.length - b.name.length;
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return pool.first.id;
}

// ---- headings ----

const _headWords = '(?:push|pull|legs?|upper|lower|full body|chest|back|arms?|shoulders?|core|abs|'
    'picioare|piept|spate|brate|umeri|fund|sus|jos)';
const _dayWords = 'monday|tuesday|wednesday|thursday|friday|saturday|sunday|luni|marti|miercuri|joi|vineri|sambata|duminica';
final _headRe = <RegExp>[
  RegExp(r'^(?:day|ziua|zi|week|saptamana|workout|session|antrenament)\s*\d+\b.*$'),
  RegExp('^(?:$_dayWords)\\b.*\$'),
  RegExp('^$_headWords(?:\\s+(?:and|si|/|\\+)\\s+$_headWords)*'
      '(?:\\s+(?:day|workout|body|session|ziua))?(?:\\s+(?:[a-d]|\\d+))?\$'),
];

/// The heading text, or null if [line] is no heading.
String? _heading(String line) {
  if (line.startsWith('#')) {
    final t = line.replaceFirst(RegExp(r'^#+\s*'), '').replaceFirst(RegExp(r'[:\s]+$'), '');
    return t.isEmpty ? null : t;
  }
  if (line.endsWith(':')) {
    final t = line.replaceFirst(RegExp(r'^[\s*_\-•]+'), '').replaceFirst(RegExp(r'[:*_\s]+$'), '');
    return t.isEmpty ? null : t;
  }
  final plain = _tokens(line.replaceAll(RegExp(r'[*_]'), ''), stem: false, digits: true).join(' ');
  for (final re in _headRe) {
    if (re.hasMatch(plain)) return line.replaceAll(RegExp(r'[*_]'), '').trim();
  }
  return null;
}

// ---- cleaning ----

String _stripNoise(String line) {
  var s = line.replaceAll(RegExp(r'\([^)]*\)|\[[^\]]*\]'), ' ');
  s = s.replaceFirst(RegExp(r'^\s*(?:[-–—•*·▪►>]+|\d+\s*[.)])\s*'), '');
  s = s.replaceAll(RegExp(r'[*_]'), '');
  s = s.replaceAll(RegExp(r'@\s*\d+(?:[.,]\d+)?\s*(?:kg|lbs?|kilo)?', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\b\d+\s*[x×]\s*\d+(?:\s*[-–]\s*\d+)?\s*(?:s|sec|secs|min)?\b', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\b\d+\s*[x×](?=\s|$)', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\b[x×]\s*\d+\b', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\brpe\s*\d+(?:[.,]\d+)?', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\b\d+(?:[.,]\d+)?\s*(?:kg|lbs?|kilo)\b', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\b\d+\s*(?:sets?|reps?|seturi|repetari|sec|secs|min|mins|s)\b', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\bsuperset\b', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'\b1\s*-?\s*arm\b', caseSensitive: false), 'one arm');
  return s;
}

const _diacritics = {
  'ă': 'a', 'â': 'a', 'î': 'i', 'ș': 's', 'ş': 's', 'ț': 't', 'ţ': 't', 'á': 'a', 'à': 'a', 'é': 'e', 'è': 'e', //
  'í': 'i', 'ó': 'o', 'ö': 'o', 'ú': 'u', 'ü': 'u', 'ä': 'a', 'ñ': 'n',
};

List<String> _tokens(String s, {bool stem = true, bool digits = false}) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().replaceAll(RegExp("['’`]"), '').runes) {
    final c = String.fromCharCode(r);
    b.write(_diacritics[c] ?? c);
  }
  return [
    for (final w in b.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').split(' '))
      if (w.isNotEmpty && (digits || !RegExp(r'^\d+$').hasMatch(w))) stem ? _stem(w) : w,
  ];
}

String _stem(String w) {
  if (w == 'ups') return 'up'; // pull-ups, push-ups, sit-ups
  if (w.length <= 3 || !w.endsWith('s')) return w;
  if (w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
  if (RegExp(r'(?:ches|shes|sses|xes)$').hasMatch(w)) return w.substring(0, w.length - 2);
  if (w.endsWith('ss') || w.endsWith('us') || w.endsWith('is')) return w;
  return w.substring(0, w.length - 1);
}

/// Lowercase, no diacritics, singular, aliases applied; one space between
/// the tokens.
String _normalize(String s) {
  var t = ' ${_tokens(s).join(' ')} ';
  for (final e in _aliasList) {
    if (t.contains(e.$1)) t = t.replaceAll(e.$1, e.$2);
  }
  return t.trim().replaceAll(RegExp(r' +'), ' ');
}

Set<String> _nameTokens(String name) =>
    {for (final t in _tokens(name)) if (!_toolWords.contains(t) && t != 'bar' && !_stop.contains(t)) t};

/// Dice score of [q] against [c]; 0 unless [q] is mostly covered.
double _score(Set<String> q, Set<String> c) {
  if (q.isEmpty || c.isEmpty) return 0;
  final n = q.where(c.contains).length;
  if (n == 0 || n / q.length < 0.66) return 0;
  return 2 * n / (q.length + c.length);
}

const _minScore = 0.6;

bool _toolFits(String t, CatalogExercise v) {
  final n = ' ${_tokens(v.name).join(' ')} ';
  switch (t) {
    case 'barbell':
      return v.equipment == 'barbell';
    case 'dumbbell':
      return v.equipment == 'dumbbell';
    case 'cable':
      return v.equipment == 'cable';
    case 'machine':
      return v.equipment == 'machine';
    case 'smith':
      return n.contains(' smith ');
    case 'kettlebell':
      return v.equipment.startsWith('kettlebell');
    case 'ez':
      return v.equipment == 'e-z curl bar' || n.contains(' ez ');
    case 'bodyweight':
      return v.equipment == 'body only';
  }
  return true;
}

const _toolWords = {'barbell', 'dumbbell', 'cable', 'machine', 'smith', 'kettlebell', 'ez', 'bodyweight'};
const _looseWords = {'seated', 'standing', 'bar'};
const _stop = {'with', 'the', 'on', 'a', 'an', 'of', 'and', 'to', 'in', 'at', 'for', 'cu', 'la', 'de', 'pe', 'si', 'din', 'al'};
const _equipOrder = ['barbell', 'dumbbell', 'e-z curl bar', 'cable', 'machine', 'kettlebells', 'bands', 'body only'];

/// The whole text (after tool words go) is one word: the move it stands for.
const _exact = <String, String>{
  'bench': 'bench press',
  'row': 'bent over row',
  'curl': 'bicep curl',
  'press': 'shoulder press',
  'fly': 'fly',
  'flye': 'fly',
  'raise': 'lateral raise',
  'extension': 'triceps extension',
  'tricep extension': 'triceps extension',
  'calf': 'calf raise',
  'pulldown': 'lat pulldown',
  'lat': 'lat pulldown',
};

/// Phrase aliases: abbreviations, other spellings and Romanian names, all
/// to English names of the list. Keys and values are plain words; they are
/// normalized (no diacritics, singular) when the list is built.
const aliasMap = <String, String>{
  // abbreviations
  'ohp': 'shoulder press',
  'overhead press': 'shoulder press',
  'rdl': 'romanian deadlift',
  'sldl': 'stiff legged deadlift',
  'bss': 'bulgarian split squat',
  'db': 'dumbbell',
  'bb': 'barbell',
  'kb': 'kettlebell',
  'bw': 'bodyweight',
  'body weight': 'bodyweight',
  'sa': 'one arm',
  'single arm': 'one arm',
  'dl': 'deadlift',
  'smith machine': 'smith',
  // other spellings
  'skull crusher': 'skullcrusher',
  'pullup': 'pull up',
  'pushup': 'push up',
  'chinup': 'chin up',
  'leg ext': 'leg extension',
  'ham curl': 'leg curl',
  'hamstring curl': 'leg curl',
  'tricep pushdown': 'triceps pushdown',
  'pushdown': 'triceps pushdown',
  'pressdown': 'triceps pushdown',
  'flyes': 'fly',
  'calves': 'calf',
  'situp': 'sit up',
  'lat pull down': 'lat pulldown',
  'pull down': 'lat pulldown',
  'shoulder raise': 'lateral raise',
  'side raise': 'lateral raise',
  'rear delt fly': 'reverse fly',
  'rear delt raise': 'reverse fly',
  'back squat': 'squat',
  'ab wheel': 'ab rollout',
  'chest fly': 'fly',
  'pec deck': 'fly machine',
  'seated row': 'seated cable row',
  'cable row': 'seated cable row',
  't bar': 't bar row',
  // Romanian
  'impins la piept inclinat': 'incline bench press',
  'impins la piept': 'bench press',
  'impins inclinat': 'incline bench press',
  'presa piept': 'chest press',
  'presa pentru piept': 'chest press',
  'presa umeri': 'shoulder press',
  'presa pentru umeri': 'shoulder press',
  'impins deasupra capului': 'shoulder press',
  'impins militar': 'shoulder press',
  'tractiuni supinate': 'chin up',
  'tractiuni': 'pull up',
  'tractiune': 'pull up',
  'genuflexiuni frontale': 'front squat',
  'genuflexiuni goblet': 'goblet squat',
  'genuflexiuni': 'squat',
  'genuflexiune': 'squat',
  'indreptari romanesti': 'romanian deadlift',
  'indreptari cu picioare drepte': 'stiff legged deadlift',
  'indreptari': 'deadlift',
  'indreptare': 'deadlift',
  'flotari': 'push up',
  'flotare': 'push up',
  'fandari bulgaresti': 'bulgarian split squat',
  'fandari': 'lunge',
  'fandare': 'lunge',
  'abdomene': 'crunch',
  'flexii picioare': 'leg curl',
  'flexii pentru picioare': 'leg curl',
  'flexii femurali': 'leg curl',
  'flexii ciocan': 'hammer curl',
  'flexii biceps': 'bicep curl',
  'flexii': 'bicep curl',
  'ramat aplecat': 'bent over row',
  'ramat la cablu': 'seated cable row',
  'ramat sub bara': 'inverted row',
  'ramat': 'row',
  'tras la piept': 'lat pulldown',
  'tras la lat': 'lat pulldown',
  'tragere la piept': 'lat pulldown',
  'tras vertical': 'lat pulldown',
  'presa picioare': 'leg press',
  'presa pentru picioare': 'leg press',
  'extensii picioare': 'leg extension',
  'extensii pentru picioare': 'leg extension',
  'extensii triceps la scripete': 'triceps pushdown',
  'extensii triceps la cablu': 'triceps pushdown',
  'extensii triceps': 'triceps extension',
  'ridicari pe varfuri': 'calf raise',
  'ridicari pe varf': 'calf raise',
  'ridicari laterale': 'lateral raise',
  'ridicari frontale': 'front raise',
  'ridicari bazin': 'hip thrust',
  'ridicari picioare': 'hanging leg raise',
  'ridicari umeri': 'shrug',
  'ridicari din umeri': 'shrug',
  'fluturari inverse': 'reverse fly',
  'fluturari': 'fly',
  'scandura': 'plank',
  'pod fesier': 'glute bridge',
  'haltera': 'barbell',
  'halterei': 'barbell',
  'gantera': 'dumbbell',
  'gantere': 'dumbbell',
  'cablu': 'cable',
  'cabluri': 'cable',
  'scripete': 'cable',
  'aparat': 'machine',
  'inclinat': 'incline',
  'inclinata': 'incline',
};

final List<(String, String)> _aliasList = () {
  final list = <(String, String)>[];
  for (final e in aliasMap.entries) {
    final k = _tokens(e.key).join(' ');
    final v = _tokens(e.value).join(' ');
    if (k.isEmpty || k == v) continue;
    list.add((' $k ', ' $v '));
  }
  // Longest phrase first, then alphabetical (deterministic).
  list.sort((a, b) {
    final c = b.$1.split(' ').length - a.$1.split(' ').length;
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return list;
}();
