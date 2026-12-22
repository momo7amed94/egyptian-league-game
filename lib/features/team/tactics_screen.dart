import 'package:flutter/material.dart';
import 'game_plan_screen.dart';

/// The tactics used to be one long screen. They are three now, and anything
/// that still points at "tactics" lands on the game plan.
class TacticsScreen extends StatelessWidget {
  const TacticsScreen({super.key});

  @override
  Widget build(BuildContext context) => const GamePlanScreen();
}
