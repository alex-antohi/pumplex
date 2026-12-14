import 'package:flutter/widgets.dart';
import 'package:gym_app/views/workout_layout.dart';

/// The scene of a workout view of [size]: it never moves (D440). The exercise
/// list starts at its bottom.
Rect sceneShown(Size size, [double inset = 0]) => workoutFrame(size, inset).scene;
