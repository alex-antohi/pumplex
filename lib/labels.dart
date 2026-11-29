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

/// A plan day kind's text (FULL BODY, PUSH DAY ...): `plan.kind.<kind>`.
String planKindLabel(String kind) => tOr('plan.kind.$kind', kind.toUpperCase());

/// A plan day's text: the lifter's name for it, else its kind's text,
/// else DAY n (its place in [plan]; 1 when not found).
String planDayLabel(PlanDay d, [Plan? plan]) => (d.name?.trim().isNotEmpty ?? false)
    ? d.name!
    : d.kind != null
        ? planKindLabel(d.kind!)
        : t('plan.dayN', {'n': ((plan?.days.indexWhere((x) => x.id == d.id) ?? -1) + 1).clamp(1, 99)});
