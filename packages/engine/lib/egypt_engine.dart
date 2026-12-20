/// The whole match engine as one import.
///
/// Pure Dart: `dart:math` and nothing else. The app, the tests and the
/// scheduled resolver all call these same lines, so a result computed on a
/// server is the result the phone would have computed from the same inputs.
library;

export 'engine.dart';
export 'round.dart';
