// The lifting buddy's line picker (D231, ticket 02): one line per event,
// coach talk only.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/game/buddy.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart' show SetLog;

/// Records hold their map by identity: compare the key and the values.
void same(Object? line, String key, Map<String, Object> args) {
  final l = line as BuddyLine?;
  expect([l?.key, l?.args], [key, args]);
}

void main() {
  BuddyLine? say(BuddyEvent e, {int sets = 0, SetLog next = const SetLog(), SetLog? done, List<SetLog> last = const [], bool loaded = true, bool lastCard = false, int target = 3, bool first = false}) =>
      buddyLine(e, name: 'Back Squat', sets: sets, next: next, done: done, lastTime: last, loaded: loaded, lastCard: lastCard, target: target, firstWorkout: first);

  group('card show: the set plan', () {
    test('a weighted set: set number, kilos and reps', () {
      same(say(BuddyEvent.show, sets: 1, next: const SetLog(kg: 60, reps: 8)), 'buddy.setPlan', {'n': 2, 'kg': 60.0, 'reps': 8});
    });
    test('a bodyweight set: no kilos', () {
      same(say(BuddyEvent.show, next: const SetLog(kg: 0, reps: 12), loaded: false), 'buddy.setPlanBw', {'n': 1, 'reps': 12});
      same(say(BuddyEvent.show, next: const SetLog(reps: 12)), 'buddy.setPlanBw', {'n': 1, 'reps': 12});
    });
    test('added weight on a bodyweight move shows the kilos', () {
      expect(say(BuddyEvent.show, next: const SetLog(kg: 10, reps: 6), loaded: false)?.key, 'buddy.setPlan');
    });
    test('no values yet: the set number only', () {
      same(say(BuddyEvent.show, sets: 2), 'buddy.setOnly', {'n': 3});
    });
    test('the first workout adds the working-set rule, before the first set only', () {
      final l = say(BuddyEvent.show, next: const SetLog(kg: 20, reps: 10), first: true)!;
      expect(l.key, 'buddy.firstSet');
      same(l.args['plan'], 'buddy.setPlan', {'n': 1, 'kg': 20.0, 'reps': 10});
      expect(say(BuddyEvent.show, sets: 1, next: const SetLog(kg: 20, reps: 10), first: true)?.key, 'buddy.setPlan');
    });
  });

  group('DONE', () {
    test('my turn', () {
      expect(say(BuddyEvent.done, sets: 1, done: const SetLog(kg: 50, reps: 8))?.key, 'buddy.myTurn');
    });
    test('beat last time: more kilos than the same set last time', () {
      final last = [const SetLog(kg: 50, reps: 8), const SetLog(kg: 55, reps: 6)];
      same(say(BuddyEvent.done, sets: 2, done: const SetLog(kg: 57.5, reps: 6), last: last), 'buddy.beatLast', {'kg': 57.5, 'lastKg': 55.0});
      // Fewer kilos, or more reps at the same kilos: my turn.
      expect(say(BuddyEvent.done, sets: 2, done: const SetLog(kg: 50, reps: 6), last: last)?.key, 'buddy.myTurn');
      expect(say(BuddyEvent.done, sets: 2, done: const SetLog(kg: 55, reps: 7), last: last)?.key, 'buddy.myTurn');
      // A set past last time's count has nothing to beat.
      expect(say(BuddyEvent.done, sets: 3, done: const SetLog(kg: 90, reps: 6), last: last)?.key, 'buddy.myTurn');
    });
    test('same as last time', () {
      expect(say(BuddyEvent.done, sets: 1, done: const SetLog(kg: 50, reps: 8), last: [const SetLog(kg: 50, reps: 8)])?.key, 'buddy.sameAsLast');
      expect(say(BuddyEvent.done, sets: 1, done: const SetLog(), last: [const SetLog()])?.key, 'buddy.myTurn');
    });
    test('the last card at its target: last move', () {
      same(say(BuddyEvent.done, sets: 3, done: const SetLog(kg: 90, reps: 6), lastCard: true), 'buddy.lastMove', const <String, Object>{});
      expect(say(BuddyEvent.done, sets: 2, lastCard: true)?.key, 'buddy.myTurn'); // under the target
      expect(say(BuddyEvent.done, sets: 4, lastCard: false)?.key, 'buddy.myTurn'); // not the last card
      expect(say(BuddyEvent.done, sets: 5, lastCard: true, target: 5)?.key, 'buddy.lastMove');
    });
  });

  test('NEXT MOVE, ONE MORE SET and UNDO', () {
    same(say(BuddyEvent.next), 'buddy.nextMove', {'name': 'Back Squat'});
    expect(say(BuddyEvent.more)?.key, 'buddy.oneMore');
    // UNDO took set 3 back: 2 sets are left.
    same(say(BuddyEvent.undo, sets: 2), 'buddy.undo', {'n': 3});
    // A hold took set 1 back (D278): the line names it.
    same(buddyLine(BuddyEvent.undo, name: 'Back Squat', sets: 2, undone: 1), 'buddy.undo', {'n': 1});
  });

  group('the hub on HOME (D271, D273)', () {
    test("today's day: its moves and when it was last done", () {
      final l = hubFacts(HubDay.today, name: 'LEGS', moves: 5, daysAgo: 8).first;
      expect([l.key, l.args['day'], l.args['moves']], ['buddy.hub.todayLast', 'LEGS', 5]);
      same(l.args['ago'], 'buddy.hub.ago', {'days': 8});
      same(hubFacts(HubDay.today, name: 'LEGS', moves: 5, daysAgo: 0).first.args['ago'], 'buddy.hub.agoToday', const <String, Object>{});
      same(hubFacts(HubDay.today, name: 'LEGS', moves: 5, daysAgo: 1).first.args['ago'], 'buddy.hub.yesterday', const <String, Object>{});
      same(hubFacts(HubDay.today, name: 'LEGS', moves: 5).first, 'buddy.hub.todayNew', {'day': 'LEGS', 'moves': 5});
    });
    test('another day open says which day is today', () {
      same(hubFacts(HubDay.other, name: 'PUSH', today: 'LEGS', moves: 4).first, 'buddy.hub.other', {'today': 'LEGS', 'day': 'PUSH'});
    });
    test('no plan: the no-plan line; with picked moves their count', () {
      same(hubFacts(HubDay.noPlan).single, 'buddy.hub.noPlan', const <String, Object>{});
      same(hubFacts(HubDay.picked, moves: 3).first, 'buddy.hub.picked', {'moves': 3});
    });
    test('LAST TIME with no plan: no day is today; with a plan its row name is used only there', () {
      expect(hubFacts(HubDay.last, name: 'PUSH', moves: 4, daysAgo: 2).first.key, 'buddy.hub.dayLast');
      final facts = hubFacts(HubDay.other, name: 'PUSH', row: 'LAST TIME', today: 'LEGS', moves: 4, daysAgo: 2);
      same(facts[0], 'buddy.hub.other', {'today': 'LEGS', 'day': 'LAST TIME'});
      expect(facts[1].args['day'], 'PUSH');
    });
    test('the picked moves of a lifter with a plan: no "not done yet"', () {
      final facts = hubFacts(HubDay.oneOff, name: 'FREE WORKOUT', today: 'LEGS', moves: 2);
      expect([for (final f in facts) f.key], ['buddy.hub.other', 'buddy.hub.picked']);
    });
    test('the next facts: the day, the sets of last time, the top set per move', () {
      final facts = hubFacts(HubDay.today, name: 'LEGS', moves: 2, daysAgo: 8, lastSets: 14, tops: [
        (name: 'Back Squat', set: const SetLog(kg: 100, reps: 5)),
        (name: 'Lunge', set: const SetLog(kg: 0, reps: 12)),
      ]);
      expect([for (final f in facts) f.key], ['buddy.hub.todayLast', 'buddy.hub.lastSets', 'buddy.hub.top', 'buddy.hub.topBw']);
      same(facts[1], 'buddy.hub.lastSets', {'day': 'LEGS', 'count': 14});
      same(facts[2], 'buddy.hub.top', {'name': 'Back Squat', 'kg': 100.0, 'reps': 5});
      same(facts[3], 'buddy.hub.topBw', {'name': 'Lunge', 'reps': 12});
    });
    test("another day's next fact is that day's own line", () {
      final facts = hubFacts(HubDay.other, name: 'PUSH', today: 'LEGS', moves: 4, daysAgo: 3);
      expect([for (final f in facts) f.key], ['buddy.hub.other', 'buddy.hub.dayLast']);
      expect(hubFacts(HubDay.other, name: 'PUSH', today: 'LEGS', moves: 4)[1].key, 'buddy.hub.dayNew');
    });
    test('the top set of a move: heaviest, then most reps; none with no values', () {
      expect(topSet(const [SetLog(kg: 60, reps: 8), SetLog(kg: 80, reps: 3), SetLog(kg: 80, reps: 5), SetLog()]), const SetLog(kg: 80, reps: 5));
      expect(topSet(const [SetLog()]), isNull);
    });
    test('HISTORY on HOME: the count and the last workout, or none yet', () {
      same(hubHistory(day: 'LEGS', count: 3, date: '5 Dec', sets: 14), 'buddy.hub.history', {'day': 'LEGS', 'times': 3, 'date': '5 Dec', 'count': 14});
      same(hubHistory(day: 'LEGS', count: 0), 'buddy.hub.historyNone', {'day': 'LEGS'});
      same(hubHistory(count: 12, date: '5 Dec', sets: 9), 'buddy.hub.historyAll', {'times': 12, 'date': '5 Dec', 'count': 9});
      same(hubHistory(count: 0), 'buddy.hub.historyEmpty', const <String, Object>{});
    });
  });

  test('the target: last time\'s set count, else 3', () {
    expect(buddyTarget(null), 3);
    expect(buddyTarget(0), 3);
    expect(buddyTarget(5), 5);
  });

  group('result lines after SAVE (D378, D282)', () {
    ({String name, bool bodyweight, List<SetLog> log, List<SetLog> before}) move(String name, List<double> now, List<double> before, {bool bw = false}) => (
          name: name,
          bodyweight: bw,
          log: [for (final kg in now) SetLog(kg: kg, reps: 5)],
          before: [for (final kg in before) SetLog(kg: kg, reps: 5)],
        );

    List<String> keys(List<BuddyLine> l) => [for (final x in l) x.key];

    test('sets and the comparison with last time, then the next day', () {
      final l = resultLines(day: 'PUSH', sets: 14, lastSets: 12, next: 'PULL');
      expect(keys(l), ['buddy.result.more', 'buddy.result.next']);
      expect(l.first.args, {'day': 'PUSH', 'count': 14, 'n': 2});
      expect(l.last.args, {'day': 'PULL'});
      expect(resultLines(day: 'PUSH', sets: 9, lastSets: 12).single.key, 'buddy.result.fewer');
      expect(resultLines(day: 'PUSH', sets: 9, lastSets: 12).single.args['n'], 3);
      expect(resultLines(day: 'PUSH', sets: 12, lastSets: 12).single.key, 'buddy.result.same');
      expect(resultLines(day: 'PUSH', sets: 12).single.key, 'buddy.result.sets');
    });

    test('the XP and the exercises, after the sets line', () {
      final l = resultLines(day: 'PUSH', sets: 3, moves: [move('bench', [60], [])], xp: 80);
      expect(keys(l), ['buddy.result.sets', 'buddy.result.meta']);
      expect(l.last.args, {'moves': 1, 'xp': 80});
    });

    test('one line per new best weight: only above the earlier all-time best', () {
      final l = resultLines(day: 'PUSH', sets: 3, moves: [
        move('bench', [60, 62.5, 60], [61, 55]),
        move('press', [40], [40]), // equal: no line
        move('fly', [10], [12]), // lower: no line
        move('row', [50], []), // never done with weight: no best to beat
        move('pull-up', [10], [5], bw: true), // bodyweight: no line
        move('squat', [100], [90]),
      ]);
      expect(keys(l), ['buddy.result.sets', 'buddy.result.best', 'buddy.result.best']);
      expect(l[1].args, {'name': 'bench', 'kg': 62.5});
      expect(l[2].args, {'name': 'squat', 'kg': 100.0});
    });
  });

  test('every line is in en and ro, with the same values; no joke words', () {
    final files = {for (final l in ['en', 'ro']) l: (jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map).cast<String, String>()};
    const keys = ['setPlan', 'setPlanBw', 'setOnly', 'firstSet', 'myTurn', 'beatLast', 'sameAsLast', 'nextMove', 'oneMore', 'undo', 'lastMove', 'reps.one', 'reps.few', 'reps.other', 'history.last', 'history.lastCount', 'history.best', 'history.bestBw', 'history.list', 'history.day', 'history.dayCount', 'result.sets', 'result.more', 'result.fewer', 'result.same', 'result.best', 'result.next'];
    final holes = RegExp(r'\{(\w+)\}');
    for (final k in keys) {
      final en = files['en']!['buddy.$k'], ro = files['ro']!['buddy.$k'];
      expect(en, isNotNull, reason: k);
      expect(ro, isNotNull, reason: k);
      expect(holes.allMatches(ro!).map((m) => m[1]).toSet(), holes.allMatches(en!).map((m) => m[1]).toSet(), reason: k);
      expect(en, isNot(contains('!')), reason: 'coach talk, calm: $k');
      for (final w in ['beast', 'crush', 'awesome', 'lol', 'haha', 'legend']) {
        expect(en.toLowerCase(), isNot(contains(w)), reason: k);
      }
    }
  });

  group('TIP cues (D234)', () {
    test('every pattern a card uses has a cue in en and ro', () {
      final catalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
      final files = {for (final l in ['en', 'ro']) l: (jsonDecode(File('assets/i18n/$l.json').readAsStringSync()) as Map).cast<String, String>()};
      final patterns = {for (final g in catalog.groups) g.pattern};
      for (final p in patterns) {
        expect(buddyTips.containsKey(p) || p == null, isTrue, reason: 'no cues for pattern $p');
        for (final k in buddyTipKeys(p)) {
          for (final l in ['en', 'ro']) {
            expect(files[l]![k], isNotEmpty, reason: '$l $k');
          }
        }
      }
      // No cue key without a text, and no text without a key.
      final all = {for (final p in buddyTips.keys) ...buddyTipKeys(p)};
      expect(files['en']!.keys.where((k) => k.startsWith('buddy.tip.')).toSet(), all);
      expect(files['ro']!.keys.where((k) => k.startsWith('buddy.tip.')).toSet(), all);
    });

    test('a tap steps through the cues of the pattern, then the general cue, round and round', () {
      String? tip(String? p, int n) => buddyLine(BuddyEvent.tap, name: 'x', sets: 0, pattern: p, tapStep: n)?.key;
      expect([for (var n = 0; n < 4; n++) tip('hpush', n)], ['buddy.tip.hpush.1', 'buddy.tip.hpush.2', 'buddy.tip.any.1', 'buddy.tip.hpush.1']);
      expect([tip('biceps', 0), tip('biceps', 1)], ['buddy.tip.biceps.1', 'buddy.tip.any.1']);
      expect([tip(null, 0), tip('nope', 3)], ['buddy.tip.any.1', 'buddy.tip.any.1']);
    });
  });

  group('a tap after the tips: last time, the best, HISTORY (D452)', () {
    const last = [SetLog(kg: 80, reps: 8), SetLog(kg: 80, reps: 8), SetLog(kg: 77.5, reps: 7)];
    const best = SetLog(kg: 85, reps: 6);
    const past = [(date: '12 Dec', log: last, sets: 3), (date: '8 Dec', log: <SetLog>[SetLog(), SetLog()], sets: 2)];
    // 'biceps' has two cues with the general one, so the facts start at tap 2.
    BuddyLine? fact(int n, {List<SetLog>? last, int lastSets = 0, SetLog? best, List<PastWorkout> past = const []}) =>
        buddyLine(BuddyEvent.tap, name: 'x', sets: 0, pattern: 'biceps', historyLast: last, historyLastSets: lastSets, best: best, past: past, tapStep: 2 + n);

    test('last time, the best, HISTORY, then the first tip again', () {
      same(fact(0, last: last, lastSets: 3, best: best, past: past), 'buddy.history.last', {'sets': last});
      same(fact(1, last: last, lastSets: 3, best: best, past: past), 'buddy.history.best', {'kg': 85.0, 'reps': 6});
      final history = fact(2, last: last, lastSets: 3, best: best, past: past)!;
      expect(history.key, 'buddy.history.list');
      final lines = history.args['lines']! as List<BuddyLine>;
      same(lines[0], 'buddy.history.day', {'date': '12 Dec', 'sets': last});
      same(lines[1], 'buddy.history.dayCount', {'date': '8 Dec', 'count': 2});
      expect(fact(3, last: last, lastSets: 3, best: best, past: past)?.key, 'buddy.tip.biceps.1');
    });
    test('an empty part is skipped; with no history the tips only', () {
      expect(fact(0)?.key, 'buddy.tip.biceps.1');
      same(fact(0, best: best), 'buddy.history.best', {'kg': 85.0, 'reps': 6});
      expect(fact(1, best: best)?.key, 'buddy.tip.biceps.1');
    });
    test('a bodyweight move: set count last time, reps for the best', () {
      same(fact(0, last: const [SetLog(), SetLog()], lastSets: 2), 'buddy.history.lastCount', {'count': 2});
      same(fact(0, best: const SetLog(kg: 0, reps: 15)), 'buddy.history.bestBw', {'reps': 15});
    });
  });
}
