// Past workouts for a test, written as a map date -> day (short to read),
// turned into the `sessions_v4` text the store reads: one record per date,
// its id is the date (so the CRITICAL! seed is the date).

import 'dart:convert';

String v4(String dayMapJson) {
  final days = jsonDecode(dayMapJson) as Map<String, dynamic>;
  return jsonEncode([
    for (final MapEntry(key: date, value: d as Map) in days.entries)
      {
        'id': date,
        'day': date,
        if (d['firstMarkAt'] != null) 'startedAt': d['firstMarkAt'],
        'endedAt': d['lastMarkAt'] ?? d['firstMarkAt'] ?? '${date}T23:59:59',
        'exercises': d['exercises'],
      },
  ]);
}
