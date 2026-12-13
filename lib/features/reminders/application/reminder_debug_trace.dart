import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

void reminderDebugTrace(
  String event, {
  Map<String, Object?> fields = const <String, Object?>{},
}) {
  if (!kDebugMode) {
    return;
  }
  developer.log(
    'event=$event fields=${jsonEncode(fields)}',
    name: 'momentum.reminders.trace',
  );
}
