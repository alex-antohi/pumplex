// The burger and the Menu (burger-menu build ticket 03; D539, D541, D542,
// D580-D590, D593, D594, D597). The Menu opens from the burger on Home only.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/i18n.dart';
import 'package:gym_app/links.dart';
import 'package:gym_app/sound.dart';

import 'support.dart';

class _Quiet implements SoundOut {
  final ids = <String>[];
  @override
  void play(String id) => ids.add(id);
}

/// A phone on Home with the fake file channel and no speaker.
Future<(Phone, Files)> onHome(WidgetTester t) async {
  final files = Files(t);
  final before = Sfx.out;
  Sfx.out = _Quiet();
  addTearDown(() {
    Sfx.out = before;
    Sfx.on.value = true;
  });
  final p = await phone(t, plan: threeDays());
  await p.open();
  return (p, files);
}

Finder get burger => k('menu-open');
Finder get menu => k('menu-sheet');

Future<void> openMenu(WidgetTester t) => tapOn(t, burger);

/// The visible text of Menu row [id].
String rowText(WidgetTester t, String id) => [
      for (final e in find.descendant(of: k(id), matching: find.byType(Text)).evaluate()) (e.widget as Text).data ?? '',
    ].join(' ');

void main() {
  flowSetUp();

  testWidgets('the burger shows on Home at the top left, before the logo (D585)', (t) async {
    await onHome(t);
    expect(burger.hitTestable(), findsOneWidget);
    final b = t.getRect(burger);
    expect(b.left, lessThan(20));
    expect(b.width, greaterThanOrEqualTo(44));
    expect(b.height, greaterThanOrEqualTo(44));
    expect(b.right, lessThanOrEqualTo(t.getRect(find.text('PUMPLEX').first).left + 1));
  });

  testWidgets('the burger shows during a workout too (D541)', (t) async {
    final (p, _) = await onHome(t);
    p.store.openCard('d1');
    p.store.setNextSetLog(squat, kg: 40, reps: 8);
    p.store.addSet(squat);
    await p.open();
    expect(p.savedWorkoutOpen, isTrue);
    await openMenu(t);
    expect(menu, findsOneWidget);
  });

  testWidgets('no burger in setup; the profile sheet covers it (D541, ticket 09)', (t) async {
    final p = await phone(t, profile: null);
    await p.open();
    expect(burger, findsNothing);
    final (_, _) = await onHome(t);
    await openProfile(t);
    // The profile is a sheet over Home: the burger stays under its barrier and takes no tap.
    expect(burger.hitTestable(), findsNothing);
  });

  testWidgets('the level title is gone from the top bar; the level bar stays (D586, D597)', (t) async {
    await onHome(t);
    expect(k('top-title'), findsNothing);
    expect(k('top-level'), findsOneWidget);
  });

  testWidgets('the Menu: no title, LANGUAGE, SOUND, CONTACT, PRIVACY POLICY, the version line (D580, D588)', (t) async {
    await onHome(t);
    await openMenu(t);
    expect(menu, findsOneWidget);
    expect(rowText(t, 'menu-build-plan'), 'BUILD A PLAN FOR ME');
    expect(t.getRect(k('menu-build-plan')).top, lessThan(t.getRect(k('menu-language')).top), reason: 'its own group, first');
    expect(rowText(t, 'menu-language'), contains('LANGUAGE'));
    expect(rowText(t, 'menu-sound'), 'SOUND ON');
    expect(rowText(t, 'menu-contact'), 'CONTACT');
    expect(rowText(t, 'menu-privacy'), 'PRIVACY POLICY');
    expect(find.text('PUMPLEX 1.0.2'), findsOneWidget);
    expect(find.text('MENU'), findsNothing, reason: 'no title row');
    final top = t.getRect(k('menu-language')).top;
    for (final id in ['menu-sound', 'menu-contact', 'menu-privacy']) {
      expect(t.getRect(k(id)).top, greaterThan(top), reason: id);
      expect(t.getRect(k(id)).height, greaterThanOrEqualTo(48), reason: id);
    }
  });

  testWidgets('one back closes the Menu only (D542)', (t) async {
    await onHome(t);
    await openMenu(t);
    await t.binding.handlePopRoute();
    await frames(t);
    expect(menu, findsNothing);
    expect(burger.hitTestable(), findsOneWidget);
    expect(k('top-level'), findsOneWidget);
  });

  testWidgets('a tap outside closes the Menu', (t) async {
    await onHome(t);
    await openMenu(t);
    await t.tapAt(const Offset(300, 20));
    await frames(t);
    expect(menu, findsNothing);
  });

  testWidgets('LANGUAGE switches EN / RO at once; the Menu stays open and its texts change (D581, D593)', (t) async {
    await onHome(t);
    await openMenu(t);
    expect(rowText(t, 'menu-language'), contains('EN'));
    await tapKey(t, 'menu-language');
    expect(menu, findsOneWidget);
    expect(I18n.instance.language, 'ro');
    expect(rowText(t, 'menu-language'), contains('LIMBA'));
    expect(rowText(t, 'menu-sound'), 'SUNET PORNIT');
    expect(rowText(t, 'menu-privacy'), 'CONFIDENȚIALITATE');
    await tapKey(t, 'menu-language');
    expect(menu, findsOneWidget);
    expect(I18n.instance.language, 'en');
    expect(rowText(t, 'menu-language'), contains('LANGUAGE'));
    expect(rowText(t, 'menu-sound'), 'SOUND ON');
  });

  testWidgets('SOUND switches with sound.on / sound.off; the Menu stays open (D584)', (t) async {
    final (p, _) = await onHome(t);
    await openMenu(t);
    await tapKey(t, 'menu-sound');
    expect(menu, findsOneWidget);
    expect(Sfx.on.value, isFalse);
    expect(p.prefs.getBool(Sfx.prefsKey), isFalse);
    expect(rowText(t, 'menu-sound'), 'SOUND OFF');
    await tapKey(t, 'menu-sound');
    expect(Sfx.on.value, isTrue);
    expect(rowText(t, 'menu-sound'), 'SOUND ON');
  });

  testWidgets('CONTACT opens the email app, PRIVACY POLICY the browser; the Menu stays open', (t) async {
    final (_, files) = await onHome(t);
    await openMenu(t);
    await tapKey(t, 'menu-contact');
    await tapKey(t, 'menu-privacy');
    expect(files.links, [contactMailto, privacyPolicyUrl]);
    expect(menu, findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
  });

  testWidgets('no app for a link: one line under the row shows the address as selectable text (D584)', (t) async {
    final (_, files) = await onHome(t);
    files.canOpenLinks = false;
    await openMenu(t);
    await tapKey(t, 'menu-contact');
    expect(find.widgetWithText(SelectableText, contactEmail), findsOneWidget);
    await tapKey(t, 'menu-privacy');
    expect(find.widgetWithText(SelectableText, privacyPolicyUrl), findsOneWidget);
    expect(menu, findsOneWidget);
  });

  testWidgets('screen readers: the burger says MENU, the rows say their text and state (D587)', (t) async {
    final handle = t.ensureSemantics();
    await onHome(t);
    expect(find.bySemanticsLabel('MENU'), findsOneWidget);
    await openMenu(t);
    expect(find.bySemanticsLabel(RegExp(r'^LANGUAGE.*EN')), findsOneWidget);
    expect(find.bySemanticsLabel('SOUND ON'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Romanian: the burger says MENIU', (t) async {
    final handle = t.ensureSemantics();
    await onHome(t);
    switchLanguage('ro');
    addTearDown(() => switchLanguage('en'));
    await frames(t);
    expect(find.bySemanticsLabel('MENIU'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('text scale 2: the rows wrap, the Menu scrolls, nothing overflows', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await onHome(t);
    await openMenu(t);
    await t.ensureVisible(find.text('PUMPLEX 1.0.2'));
    await frames(t);
    expect(find.text('PUMPLEX 1.0.2').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('BODY has no EN / RO and no SOUND; it keeps sex, head, HEIGHT, MUSCLE, WEIGHT (D539)', (t) async {
    await onHome(t);
    await openProfile(t);
    for (final key in ['sex-male', 'sex-female', 'creator-head', 'slider-HEIGHT', 'slider-MUSCLE', 'slider-WEIGHT']) {
      expect(k(key), findsOneWidget, reason: key);
    }
    for (final key in ['lang-en', 'lang-ro', 'sound']) {
      expect(k(key), findsNothing, reason: key);
    }
  });
}
