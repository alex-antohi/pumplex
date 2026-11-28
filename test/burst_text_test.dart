// The burst text in the world (D95): how long it shows and its outline.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pumplex/game/area_art.dart';
import 'package:pumplex/pumplex.dart';
import 'package:pumplex/views/area_scene.dart';

void main() {
  test('the burst text outlives the burst picture and ends before the hit animation', () {
    for (final a in areaArt.values) {
      final picture = a.burst.fold<int>(0, (t, f) => t + f.ms);
      expect(burstTextMs(a), greaterThan(picture + 300), reason: 'longer than the held picture');
      expect(burstTextMs(a), lessThan(1400), reason: 'inside the hit animation');
    }
  });

  test('the burst text has a hard dark outline on all 8 sides', () {
    final o = burstOutline(2);
    expect(o, hasLength(8));
    expect(o.every((s) => s.color == kNight && s.blurRadius == 0), isTrue);
    expect({for (final s in o) s.offset}, hasLength(8));
    // Never thinner than 1.5 px, also at a small scene scale.
    expect(burstOutline(1).first.offset.distance, greaterThanOrEqualTo(1.5));
  });

  test('the text of a set with no XP is grey, not white', () {
    expect(burstMutedInk, isNot(Colors.white));
  });
}
