import 'package:flutter/widgets.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/workout.dart';
import 'package:gym_app/views/workout_layout.dart';

/// The scene of a workout view of [size] as it shows: up by what the cards of
/// [store] need (D437). The exercise part starts at its bottom.
Rect sceneShown(Size size, LogStore store, [double inset = 0]) =>
    workoutFrame(size, inset).scene.shift(Offset(0, -workoutLift(size, workoutNeed(store), inset)));
