// The body card in the first setup and in the lifter editor's BODY tab: the
// same stage height, scale, title, HEIGHT and sex buttons (owner, 5 Dec 2026).
// The stage is what the lifter needs, with room for the tallest hair. The edit
// page adds WEIGHT, EN / RO, SOUND and the DELETE CHARACTER block (D401).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/setup.dart';
import 'package:gym_app/views/sprite.dart';
import 'fixtures/started.dart';

Profile _profile(Character c) => Profile(character: c, classId: 'paladin', difficultyId: 'sweat', areaId: 'gainsgard');

/// The real fonts: the test font is much wider than Space Mono.
Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A [w] x [h] dp phone (density 3) at text scale [text].
void _phone(WidgetTester t, double w, double h, {double text = 1}) {
  t.view.physicalSize = Size(w * 3, h * 3);
  t.view.devicePixelRatio = 3;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Future<LogStore> _store(Character? c) async {
  SharedPreferences.setMockInitialValues({if (c != null) 'profile_v1': jsonEncode(_profile(c).toJson())});
  final prefs = await SharedPreferences.getInstance();
  return LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
}

/// The first setup: no profile yet, the default character.
Future<void> _openSetup(WidgetTester t) async {
  await t.pumpWidget(GymApp(store: await _store(null)));
  await _frames(t);
  expect(find.byKey(const ValueKey('body-card')), findsOneWidget);
  expect(find.byKey(const ValueKey('delete-character')), findsNothing);
}

/// The lifter editor on its BODY tab (the level bar opens it).
Future<void> _openEdit(WidgetTester t, Character c) async {
  final store = await _store(c);
  startWorkout(store, [for (final g in store.chalkCards(const {}).take(3)) store.variantFor(g).id]);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  await t.tap(find.byKey(const ValueKey('top-level')));
  await _frames(t);
  expect(find.byKey(const ValueKey('body-card')), findsOneWidget);
  expect(find.byKey(const ValueKey('delete-character')), findsOneWidget);
}

Finder _text(String s) => find.descendant(
    of: find.byKey(const ValueKey('body-card')),
    matching: find.byWidgetPredicate((w) => w is Text && w.data?.toUpperCase() == s.toUpperCase()));

/// What the body card looks like in both flows, relative to its top-left corner.
Map<String, Object> _record(WidgetTester tt) {
  final card = tt.getRect(find.byKey(const ValueKey('body-card')));
  Rect rel(Finder f) => tt.getRect(f).shift(-card.topLeft);
  Rect relKey(String k) => rel(find.byKey(ValueKey(k)));
  double size(Finder f) => tt.widget<Text>(f).style!.fontSize!;
  final create = tt.widget<CreateView>(find.byType(CreateView));
  final theme = tt.widget<SliderTheme>(find.ancestor(of: find.byKey(const ValueKey('slider-HEIGHT')), matching: find.byType(SliderTheme)).first).data;
  final title = _text(t('body.title'));
  final labels = [t('body.height')];
  return {
    'card width': card.width,
    'stage height': create.stage.height,
    'scale': spriteGeometry(create.stage.size, create.character.height).scale,
    'slider-HEIGHT': relKey('slider-HEIGHT'),
    'value-HEIGHT': relKey('value-HEIGHT'),
    'title': rel(title),
    'title font': size(title),
    for (final l in labels) 'label $l': rel(_text(l)),
    'label font': size(_text(labels.first)),
    'value font': size(find.byKey(const ValueKey('value-HEIGHT'))),
    'track': theme.trackHeight!,
    'thumb': (theme.thumbShape as RoundSliderThumbShape).enabledThumbRadius,
    for (final k in ['sex-male', 'sex-female', 'head-outline']) k: relKey(k),
  };
}

void _same(Map<String, Object> a, Map<String, Object> b, String why) {
  expect(b.keys, a.keys, reason: why);
  for (final k in a.keys) {
    final x = a[k], y = b[k];
    if (x is Rect) {
      final r = y as Rect;
      for (final (i, (p, q)) in [(x.left, r.left), (x.top, r.top), (x.width, r.width), (x.height, r.height)].indexed) {
        expect(q, moreOrLessEquals(p, epsilon: 0.01), reason: '$why: $k (${['left', 'top', 'width', 'height'][i]}): setup $x, edit $y');
      }
    } else {
      expect(y as double, moreOrLessEquals(x as double, epsilon: 0.01), reason: '$why: $k');
    }
  }
}

/// The top of the bar under the card (NEXT): the nearest button below it.
double _barTop(WidgetTester t) {
  final card = t.getRect(find.byKey(const ValueKey('body-card')));
  final tops = [for (final b in find.byType(BrutalButton).evaluate()) t.getTopLeft(find.byWidget(b.widget)).dy].where((y) => y > card.bottom);
  return tops.reduce((a, b) => a < b ? a : b);
}

void main() {
  setUpAll(_loadFonts);

  for (final (w, h, scale) in const [(360.0, 780.0, 3.0), (411.0, 890.0, 4.0)]) {
    final name = '$w x $h dp';

    testWidgets('$name: the body card is the same in the first setup and in the lifter editor', (t) async {
      _phone(t, w, h);
      await _openSetup(t);
      final setup = _record(t);
      final setupCard = t.getRect(find.byKey(const ValueKey('body-card')));
      final nextTop = _barTop(t);
      expect(t.takeException(), isNull);
      expect(setupCard.bottom + 8, lessThanOrEqualTo(nextTop), reason: 'setup: card $setupCard, NEXT at $nextTop');

      await t.pumpWidget(const SizedBox());
      await _openEdit(t, const Character());
      final edit = _record(t);
      final editCard = t.getRect(find.byKey(const ValueKey('body-card')));
      expect(t.takeException(), isNull);
      expect(editCard.bottom + 8, lessThanOrEqualTo(h), reason: 'edit: card $editCard');
      // ignore: avoid_print
      print('$name: setup card ${setupCard.height} (top ${setupCard.top}, NEXT at $nextTop) stage ${setup['stage height']} scale ${setup['scale']}; '
          'edit card ${editCard.height} (top ${editCard.top}) margin under ${h - editCard.bottom}; sliders $setup');

      _same(setup, edit, name);
      expect(setup['scale'], scale, reason: name);
      expect(edit['scale'], scale, reason: name);

      // The edit card is the setup card plus the WEIGHT slider (the step from
      // HEIGHT to MUSCLE, twice in the edit) and the DELETE CHARACTER block:
      // the button (its 4 dp shadow is inside its box) and the 6 dp gap.
      final del = t.getRect(find.byKey(const ValueKey('delete-character')));
      final weight = t.getRect(find.byKey(const ValueKey('slider-WEIGHT'))).top - t.getRect(find.byKey(const ValueKey('slider-HEIGHT'))).top;
      expect(editCard.height, moreOrLessEquals(setupCard.height + weight + del.height + 6, epsilon: 1),
          reason: '$name: WEIGHT $weight, DELETE ${del.height}');
    });

    testWidgets('$name: the tallest hair stays inside the card, in both flows', (t) async {
      _phone(t, w, h);
      for (final edit in [false, true]) {
        await t.pumpWidget(const SizedBox());
        if (edit) {
          await _openEdit(t, const Character(hairStyle: 'mohawk', height: 100));
        } else {
          await _openSetup(t);
          await t.drag(find.byKey(const ValueKey('slider-HEIGHT')), const Offset(600, 0));
          await _frames(t, 8);
        }
        final create = t.widget<CreateView>(find.byType(CreateView));
        final why = '$name, ${edit ? 'edit' : 'setup'}';
        expect(create.character.height, 100, reason: why);
        final card = t.getRect(find.byKey(const ValueKey('body-card')));
        final geo = spriteGeometry(create.stage.size, 100);
        // The stage's top is the card's inner top (its 4 dp border); the sprite is drawn in the stage.
        final spriteTop = card.top + 4 + geo.sprite.top;
        expect(spriteTop - 4 * geo.scale, greaterThanOrEqualTo(card.top + 4), reason: '$why: mohawk');
        expect(spriteTop - bodyHairRows * geo.scale, greaterThanOrEqualTo(card.top + 4), reason: '$why: hair rows');
        final outline = t.getRect(find.byKey(const ValueKey('head-outline')));
        expect(card.contains(outline.topLeft) && card.contains(outline.bottomRight), isTrue, reason: '$why: outline $outline, card $card');
        expect(t.takeException(), isNull, reason: why);
      }
    });
  }

  test('bodyStage: the phone\'s real sizes', () {
    double scale(Rect r) => spriteGeometry(r.size, 0).scale;
    final setup = bodyStage(const Size(360, 679.33));
    final edit = bodyStage(const Size(360, 522.67), buttons: false);
    expect(setup.height, 233);
    expect(edit.height, 233);
    expect(scale(setup), 3);
    expect(scale(edit), 3);
    expect(setup.top, 12);
    expect(edit.top, 4);
    expect(scale(bodyStage(const Size(411, 790))), 4);
    expect(scale(bodyStage(const Size(411, 616), buttons: false)), 4);
    // The phone's navigation bar takes the room of one scale step.
    final low = bodyStage(const Size(360, 522.67), bottomInset: 48, buttons: false);
    expect(scale(low), 2);
    expect(low.height + 275 + 12 + 48, lessThanOrEqualTo(522.67));
    // Text 1.3 (the card grows by 80 dp per text step in the edit).
    final big = bodyStage(const Size(360, 522.67), buttons: false, textScale: 1.3);
    expect(scale(big), 2);
    expect(big.height + 275 + 80 * 0.3 + 12, lessThanOrEqualTo(522.67));
  });

  // The panel constants of [bodyStage]: the card minus the stage.
  for (final text in [1.0, 1.15, 1.3]) {
    for (final edit in [false, true]) {
      testWidgets('the panel under the stage at text $text, ${edit ? 'edit' : 'setup'}, is what bodyStage counts', (t) async {
        final k = text - 1;
        _phone(t, 360, 1400, text: text);
        if (edit) {
          await _openEdit(t, const Character());
        } else {
          await _openSetup(t);
        }
        final create = t.widget<CreateView>(find.byType(CreateView));
        final panel = t.getRect(find.byKey(const ValueKey('body-card'))).height - create.stage.height;
        final counted = edit ? 275 + 80 * k : 172 + 44 * k;
        // ignore: avoid_print
        print('text $text ${edit ? 'edit' : 'setup'}: panel $panel, counted $counted');
        expect(counted, greaterThanOrEqualTo(panel - 1e-9));
        if (text == 1.0) expect(counted, moreOrLessEquals(panel, epsilon: 1));
        expect(t.takeException(), isNull);
      });
    }
  }
}
