// Exercise labels in the current language (D68). The English names in
// lib/game/exercises.dart and the exercise list are the fallback.

import 'game/exercises.dart';
import 'game/plan.dart';
import 'i18n.dart';

/// A body part's name: `part.<id>`.
String bodyPartLabel(String id) => tOr('part.$id', bodyPartById(id)?.name ?? id);

/// A database muscle ("middle back"): `muscle.<muscle>`.
String muscleLabel(String muscle) => tOr('muscle.$muscle', muscle);

/// A modifier row's title: `axis.<id>`.
String axisLabel(ModifierAxis a) => tOr('axis.${a.id}', a.label);

/// A modifier row's "no value" chip (Flat, Both...): `axis.<id>.none`.
String axisNone(ModifierAxis a) => tOr('axis.${a.id}.none', a.none);

/// A modifier value from the exercise list ("Close Grip"): `mod.<value>`.
String modLabel(String value) => tOr('mod.$value', value);

/// The chip text of [value] of [axis] on variant [v]'s card (R2 of the
/// variation fixes): `mod.<base>.<value>` (a card's own word, "Reverse" on
/// the Wrist Curl), else `mod.<value>`. No value: the word of [v]'s tool
/// ([CatalogExercise.none]: Flat, Seated, Both Arms ...); a type with no
/// word is the move's name (Push-Up); else the global word (axisNone).
String chipLabel(ModifierAxis axis, String? value, [CatalogExercise? v]) {
  final b = v?.base.toLowerCase();
  String word(String w) => (b == null ? null : I18n.instance.lookup('mod.$b.$w')) ?? modLabel(w);
  if (value != null) return word(value);
  final none = v?.none[axis.id];
  if (none != null) return word(none);
  if (axis.id == 'type' && v != null && v.isMove) return tOr('move.$b', v.base);
  return axisNone(axis);
}

/// A plan day kind's text (FULL BODY, PUSH DAY ...): `plan.kind.<kind>`.
String planKindLabel(String kind) => tOr('plan.kind.$kind', kind.toUpperCase());

/// A plan day's text: the lifter's name for it, else its kind's text,
/// else DAY n (its place in [plan]; 1 when not found).
String planDayLabel(PlanDay d, [Plan? plan]) => (d.name?.trim().isNotEmpty ?? false)
    ? d.name!
    : d.kind != null
        ? planKindLabel(d.kind!)
        : t('plan.dayN', {'n': ((plan?.days.indexWhere((x) => x.id == d.id) ?? -1) + 1).clamp(1, 99)});
