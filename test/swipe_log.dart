// LOG SET by a swipe (D506), for the tests outside test/flows/ (swipe-log
// ticket 04). The swipe itself is the flow helper `swipeOpenSet`.

import 'package:flutter_test/flutter_test.dart';

import 'flows/support.dart' show logSet;

/// Logs the open set the way the lifter does: the flow helper `logSet`
/// (reps when the row has none, D468; a swipe right on the open set, D506).
/// [settle] false: the finger lifts and no frame is pumped after, so the
/// test sees the set's burst from its first frame, as after a tap.
Future<void> swipeLog(WidgetTester t, {bool settle = true}) => logSet(t, settle: settle ? 20 : 0);
