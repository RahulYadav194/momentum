import 'dart:async';

import 'package:flutter/material.dart';

/// Displays a Goal target date with a neutral indication of its timing.
class GoalTargetDateLabel extends StatefulWidget {
  const GoalTargetDateLabel({
    super.key,
    required this.targetDate,
    this.currentDate,
    this.clock,
  });

  final DateTime targetDate;

  /// Optional fixed reference date for deterministic, non-refreshing labels.
  final DateTime? currentDate;

  /// Optional local clock, primarily for deterministic refresh tests.
  final DateTime Function()? clock;

  @override
  State<GoalTargetDateLabel> createState() => _GoalTargetDateLabelState();
}

class _GoalTargetDateLabelState extends State<GoalTargetDateLabel>
    with WidgetsBindingObserver {
  Timer? _dateRefreshTimer;

  DateTime get _now => widget.currentDate ?? (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDateRefresh();
  }

  @override
  void didUpdateWidget(GoalTargetDateLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetDate != widget.targetDate ||
        oldWidget.currentDate != widget.currentDate ||
        oldWidget.clock != widget.clock) {
      _scheduleDateRefresh();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDate();
    } else if (state == AppLifecycleState.paused) {
      _dateRefreshTimer?.cancel();
      _dateRefreshTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dateRefreshTimer?.cancel();
    super.dispose();
  }

  void _scheduleDateRefresh() {
    _dateRefreshTimer?.cancel();
    if (widget.currentDate != null) return;

    final DateTime now = _now;
    final DateTime today = _dateOnly(now);
    final DateTime targetDay = _dateOnly(widget.targetDate);
    if (targetDay.isBefore(today)) return;

    final DateTime refreshAt = targetDay.isAfter(today)
        ? targetDay
        : DateTime(today.year, today.month, today.day + 1);
    final Duration delay = refreshAt.difference(now);
    _dateRefreshTimer = Timer(
      delay <= Duration.zero ? const Duration(seconds: 1) : delay,
      _refreshDate,
    );
  }

  void _refreshDate() {
    if (!mounted || widget.currentDate != null) return;
    _dateRefreshTimer?.cancel();
    setState(() {});
    _scheduleDateRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime today = _now;
    final DateTime targetDay = _dateOnly(widget.targetDate);
    final DateTime todayDate = _dateOnly(today);
    final String timing = targetDay.isBefore(todayDate)
        ? 'Target date passed'
        : targetDay.isAtSameMomentAs(todayDate)
        ? 'Target date is today'
        : 'Upcoming target';
    final String date = MaterialLocalizations.of(
      context,
    ).formatMediumDate(widget.targetDate);

    return Text('$timing - $date');
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
