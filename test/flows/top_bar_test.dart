// The top bar under the phone's status bar (D675, D676): the status bar shows,
// so the camera hole sits in it and every phone gets the same one-row bar:
// the burger and the logo at the left, the level button at the right of the
// same row. A cut-out changes nothing.

import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/pumplex.dart' show MegaText;

import '../fixtures/fonts.dart';
import 'support.dart';

/// The bar: the inset, 2 dp, the 44 dp row, 6 dp, the 5 dp border.
const _row = 2 + 44 + 6 + 5;

/// The two test phones (dp): 360 x 780 with a 24 dp status bar and
/// 360 x 791 with a 36 dp one; both with a 24 dp bottom inset.
const _phones = [(height: 780.0, top: 24.0), (height: 791.0, top: 36.0)];

/// A centre camera hole inside the status bar (dp).
const _hole = Rect.fromLTRB(168, 8, 188, 22);

Future<Phone> _open(WidgetTester t, ({double height, double top}) ph, {bool ro = false, bool hole = false}) async {
  await loadFonts();
  if (ro) bigRomanian(t);
  final p = await phone(t);
  t.view.physicalSize = Size(1080, ph.height * 3);
  t.view.padding = FakeViewPadding(top: ph.top * 3, bottom: 72);
  t.view.viewPadding = FakeViewPadding(top: ph.top * 3, bottom: 72);
  t.view.displayFeatures = [
    if (hole)
      DisplayFeature(
        bounds: Rect.fromLTRB(_hole.left * 3, _hole.top * 3, _hole.right * 3, _hole.bottom * 3),
        type: DisplayFeatureType.cutout,
        state: DisplayFeatureState.unknown,
      ),
  ];
  await p.show();
  return p;
}

Rect _r(WidgetTester t, Finder f) => t.getRect(f);

void main() {
  flowSetUp();

  for (final ph in _phones) {
    for (final ro in [false, true]) {
      for (final hole in [false, true]) {
        final name = '360 x ${ph.height.round()}, ${ph.top.round()} dp status bar, ${ro ? 'RO at 1.6' : 'EN at 1.0'}${hole ? ', centre hole' : ''}';

        testWidgets('Home: one row under the status bar: burger, logo, level button ($name)', (t) async {
          await _open(t, ph, ro: ro, hole: hole);
          expect(t.takeException(), isNull);
          final bar = _r(t, k('top-bar'));
          final burger = _r(t, k('menu-open'));
          final logo = _r(t, find.byType(MegaText).first);
          final level = _r(t, k('top-level'));
          // The bar colour fills the status bar; the content starts below it.
          expect(bar.top, 0);
          expect(bar.height, moreOrLessEquals(ph.top + _row), reason: 'one row: no second level row');
          for (final r in [burger, logo, level]) {
            expect(r.top, greaterThanOrEqualTo(ph.top), reason: 'below the status bar: $r');
            expect(r.bottom, lessThanOrEqualTo(bar.bottom - 5 + 0.01), reason: 'above the border: $r');
            expect(r.left, greaterThanOrEqualTo(0));
            expect(r.right, lessThanOrEqualTo(360));
          }
          // Left to right on the logo row.
          expect(burger.right, lessThanOrEqualTo(logo.left + 0.01));
          expect(level.left, greaterThanOrEqualTo(logo.right));
          expect(level.top, lessThan(logo.bottom));
          expect(level.bottom, greaterThan(logo.top));
          // The full two-line button (D560), with a 44 dp tap area (D100).
          expect(level.height, greaterThanOrEqualTo(44));
          expect(level.width, greaterThanOrEqualTo(120));
          expect(burger.height, greaterThanOrEqualTo(44));
          for (final key in ['level-button-lvl', 'level-button-title', 'level-bar']) {
            final r = _r(t, k(key));
            expect(r.left, greaterThanOrEqualTo(level.left), reason: key);
            expect(r.right, lessThanOrEqualTo(level.right + 0.01), reason: key);
            expect(r.top, greaterThanOrEqualTo(level.top), reason: key);
            expect(r.bottom, lessThanOrEqualTo(level.bottom + 0.01), reason: '$key is not cut at the bottom');
          }
          expect(k('level-button-lvl'), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }

      testWidgets('profile: a sheet over Home; the bar keeps its height and the sheet starts under it (360 x ${ph.height.round()}, ${ro ? 'RO at 1.6' : 'EN'}; ticket 09)', (t) async {
        await _open(t, ph, ro: ro);
        await openProfile(t);
        expect(t.takeException(), isNull);
        final bar = _r(t, k('top-bar'));
        expect(bar.top, 0);
        expect(bar.height, moreOrLessEquals(ph.top + _row));
        // Home stays under the sheet, with its own bar (the profile is a sheet, ticket 09).
        expect(k('menu-open'), findsOneWidget);
        expect(k('top-level'), findsOneWidget);
        expect(k('setup-language'), findsNothing);
        // The sheet, from its arrow strip down, never covers the bar.
        final arrow = _r(t, k('sheet-close'));
        expect(arrow.top, greaterThanOrEqualTo(bar.bottom));
        expect(arrow.right, lessThanOrEqualTo(360));
      });
    }
  }
}
