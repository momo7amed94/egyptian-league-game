import '../data/app_state.dart';

class S {
  static String t(String ar, String en) => AppState.I.arabic ? ar : en;
}
