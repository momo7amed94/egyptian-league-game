import 'dart:convert';
import 'dart:io';
import 'package:egypt_engine/round_json.dart';

void main() {
  final doc = jsonDecode(File(Platform.environment['DOC']!).readAsStringSync()) as Map<String, dynamic>;
  doc['clubs'] = (doc['clubs'] as Map).values.toList();
  final input = parseRoundInput(doc);
  print('parsed ${input.fixtures.length} fixtures, ${input.clubs.length} clubs');
}
