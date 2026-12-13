// LOAD BACKUP reads and checks the whole file before the phone changes
// (D421). The file has the same key names as the phone store (D424).

import 'dart:convert';

import 'game/chalk.dart';
import 'game/exercises.dart';
import 'game/forge.dart';
import 'game/model.dart';
import 'game/plan.dart';
import 'store.dart';

/// 9: XP comes from the sets (no XP events, D416), a smaller workout record
/// (D418), the chosen variants (D419). Older files are not read (D421).
const backupVersion = 9;

/// A checked file that is not all on the phone yet: the next start of the
/// store writes it again, so a load is in full or not at all.
const restorePendingKey = 'restore_pending_v1';

/// Far more than years of workouts; a bigger file is not ours.
const _maxLength = 5000000;

/// The phone values of backup file [raw] (key -> text), or null when it is
/// not a whole, good PUMPLEX backup of [backupVersion]. Every value is
/// written again from the parsed models, never copied from the file.
///
/// It does not use the exercise list: that list holds the forged moves of the
/// phone, not of the file. An exercise id it does not know stays.
Map<String, String>? readBackup(String raw) {
  if (raw.length > _maxLength) return null;
  try {
    final data = _map(jsonDecode(raw.startsWith('﻿') ? raw.substring(1) : raw));
    if (data['app'] != 'pumplex' || data['version'] != backupVersion) return null;
    return _read(data);
  } catch (_) {
    // Errors too: a wrong type in a value is a broken file, not a crash.
    return null;
  }
}

Map<String, String> _read(Map<String, dynamic> data) {
  final profile = _map(data[LogStore.profileKey]);
  _map(profile['character']);
  for (final k in ['classId', 'difficultyId', 'areaId']) {
    _text(profile[k]);
  }

  final past = [for (final j in _list(data[LogStore.sessionsKey])) _session(j, open: false)];
  final ids = {for (final s in past) s.id};
  _check(ids.length == past.length);
  var open = data[LogStore.openSessionKey] == null ? null : _session(data[LogStore.openSessionKey], open: true);
  // As the store reads it: no open workout with no set, or one already saved.
  if (open != null && (open.totalSets == 0 || ids.contains(open.id))) open = null;

  final body = [
    for (final j in _list(data[LogStore.bodyKey] ?? const []))
      BodyChange.fromJson(_map(j)..['at'] = _time(_map(j)['at'])),
  ];

  final forged = [
    for (final j in _list(data[LogStore.forgedKey] ?? const [])) ForgedMove.fromJson(_map(j)..['words'] = _texts(_map(j)['words'])),
  ];
  _check({for (final f in forged) f.id}.length == forged.length);

  final made = [
    for (final j in _list(data[LogStore.madeKey] ?? const []))
      MadeVariant.tryParse(_map(j)..['mods'] = _map(_map(j)['mods']).map((k, v) => MapEntry(k, _text(v)))) ?? _bad(),
  ];
  _check({for (final m in made) m.id}.length == made.length);

  Plan? plan;
  if (data[LogStore.planKey] != null) {
    final days = [
      for (final j in _list(_map(data[LogStore.planKey])['days']))
        PlanDay.tryParse(_map(j)..['exercises'] = _texts(_map(j)['exercises'])) ?? _bad(),
    ];
    _check(days.length <= maxPlanDays && {for (final d in days) d.id}.length == days.length);
    if (days.isNotEmpty) plan = Plan(days);
  }

  final gear = _map(data[LogStore.myGearKey] ?? const <String, dynamic>{});
  final picks = _map(data[LogStore.pickedVariantsKey] ?? const <String, dynamic>{});

  return {
    LogStore.profileKey: jsonEncode(Profile.fromJson(profile).toJson()),
    LogStore.bodyKey: jsonEncode([for (final b in body) b.toJson()]),
    LogStore.sessionsKey: jsonEncode([for (final s in past) s.toJson()]),
    if (open != null) LogStore.openSessionKey: jsonEncode(open.toJson()),
    LogStore.favoritesKey: jsonEncode(_texts(data[LogStore.favoritesKey] ?? const [])),
    LogStore.myGearKey: jsonEncode(MyGear.fromJson({
      'added': _texts(gear['added'] ?? const []),
      'removed': _texts(gear['removed'] ?? const []),
    }).toJson()),
    LogStore.forgedKey: jsonEncode([for (final f in forged) f.toJson()]),
    LogStore.madeKey: jsonEncode([for (final m in made) m.toJson()]),
    if (plan != null) LogStore.planKey: jsonEncode(plan.toJson()),
    LogStore.pickedVariantsKey: jsonEncode({for (final e in picks.entries) e.key: _texts(e.value)}),
  };
}

final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// One workout record, past or [open]. Its id stays as it is: it is the seed
/// of the CRITICAL! roll (D416).
Session _session(Object? json, {required bool open}) {
  final j = _map(json);
  _text(j['id']);
  _check(_day.hasMatch(_text(j['day'])));
  if (j['startedAt'] != null) _time(j['startedAt']);
  // The end may be before the start (the phone's clock was set back).
  _time(j[open ? 'lastMarkAt' : 'endedAt']);
  if (j['from'] != null) _check(SessionFrom.tryParse(j['from']) != null);
  for (final e in _list(j['exercises'])) {
    final x = _map(e);
    _text(x['exerciseId']);
    final sets = x['sets'];
    _check(sets is int && sets >= 0 && sets <= 9999);
    for (final l in _list(x['log'] ?? const [])) {
      _map(l);
    }
  }
  if (open) {
    _texts(j['moves']);
    _texts(j['setOrder']);
  } else {
    j.remove('lastMarkAt');
  }
  return Session.fromRecord(j);
}

Never _bad() => throw const FormatException('Not a PUMPLEX backup');

void _check(bool ok) {
  if (!ok) _bad();
}

Map<String, dynamic> _map(Object? v) => v is Map ? Map<String, dynamic>.from(v) : _bad();

List<Object?> _list(Object? v) => v is List ? v : _bad();

String _text(Object? v) => v is String && v.isNotEmpty ? v : _bad();

List<String> _texts(Object? v) => [for (final s in _list(v)) _text(s)];

String _time(Object? v) => DateTime.tryParse(_text(v)) == null ? _bad() : v as String;
