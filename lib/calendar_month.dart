// calendar_month.dart
import 'package:flutter/material.dart';
import 'database_helper.dart';

// This widget shows the monthly calendar and lets the user tap on a day to see due cards.
class CalendarMonth extends StatefulWidget {
  const CalendarMonth({super.key});

  @override
  State<CalendarMonth> createState() => CalendarMonthState();
}

// Decided to create a calendar with the current month (changes)
class CalendarMonthState extends State<CalendarMonth> {
  // Store the first day of the currently visible month.
  late DateTime _visibleMonth;

  // Map day-of-month -> list of card rows due on that day.
  Map<int, List<Map<String, dynamic>>> _dueByDay = {};

  // Set month to current month and show information for that month
  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
    _loadMonth();
  }

  // Read all cards and bucket them by the due date (1–31).
  Future<void> _loadMonth() async {
    final rows = await DatabaseHelper.instance.getAll();
    final byDay = <int, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      final d = (r['date'] as num?)?.toInt();
      if (d == null || d < 1 || d > 31) continue;
      (byDay[d] ??= []).add(r);
    }
    if (!mounted) return;
    setState(() => _dueByDay = byDay);
  }

  // Calendar will reload if cards change
  Future<void> reload() => _loadMonth();

  // Small function to see how many days are in the visible month.
  int _daysInMonth(DateTime m) {
    final beginningNextMonth = (m.month == 12)
        ? DateTime(m.year + 1, 1, 1)
        : DateTime(m.year, m.month + 1, 1);
    return beginningNextMonth.subtract(const Duration(days: 1)).day;
  }

  // Function for formatting 1st of the month (Monday start).
  int _firstWeekdayOffset(DateTime m) {
    final wd = DateTime(m.year, m.month, 1).weekday; // 1..7 (Mon..Sun)
    return wd - 1; // 0-based offset for Monday-first grid
  }

  // Function for prev month calendar
  void _prevMonth() {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
    });
  }

  // Function for next month calendar
  void _nextMonth() {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1);
    });
  }

  // List of cards for days selected on calendar
  void _openDayDetails(int day) {
    final items = _dueByDay[day] ?? [];
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: items.isEmpty
            ? const Text('No payments due on this day.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Due on $day',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  for (final r in items)
                    ListTile(
                      leading: const Icon(Icons.credit_card),
                      title: Text(r['name'] as String? ?? ''),
                      subtitle: Text(
                        // I show last 4, minimum payment, and total balance here.
                        (() {
                          final last4 = r['last4'] as String? ?? '';
                          final lastLabel =
                              last4.isNotEmpty ? ' • ****$last4' : '';
                          final minAmt =
                              ((r['minAmt'] as num?)?.toDouble() ?? 0)
                                  .toStringAsFixed(2);
                          final totalDebt =
                              ((r['totalDebt'] as num?)?.toDouble() ?? 0)
                                  .toStringAsFixed(2);
                          return 'Card$lastLabel\n'
                              'Min \$$minAmt • Total \$$totalDebt';
                        })(),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  // Layout for header, weekday labels, and calendar grid.
  @override
  Widget build(BuildContext context) {
    final monthLabel =
        '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}';
    final days = _daysInMonth(_visibleMonth);
    final offset = _firstWeekdayOffset(_visibleMonth);
    final totalCells = offset + days;
    final rows = (totalCells / 7).ceil();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Calendar header with previous/next month buttons.
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _prevMonth,
                ),
                Expanded(
                  child: Center(
                    child: Text(monthLabel,
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _nextMonth,
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Displays weekday labels (Mon..Sun).
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                _Weekday('Mon'),
                _Weekday('Tue'),
                _Weekday('Wed'),
                _Weekday('Thu'),
                _Weekday('Fri'),
                _Weekday('Sat'),
                _Weekday('Sun'),
              ],
            ),
            const SizedBox(height: 4),
            // Calendar grid rows and cells.
            Column(
              children: List.generate(rows, (r) {
                return Row(
                  children: List.generate(7, (c) {
                    final cellIndex = r * 7 + c;
                    final dayNum = cellIndex - offset + 1;
                    final inMonth = dayNum >= 1 && dayNum <= days;

                    final hasDue =
                        inMonth && (_dueByDay[dayNum]?.isNotEmpty ?? false);

                    return Expanded(
                      child: AspectRatio(
                        aspectRatio: 1, // Sqaure calendar cells
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap:
                                inMonth ? () => _openDayDetails(dayNum) : null,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: inMonth
                                    ? (hasDue
                                        ? Theme.of(context)
                                            .colorScheme
                                            .primaryContainer
                                        : Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest)
                                    : Colors.transparent,
                              ),
                              child: Stack(
                                children: [
                                  // Day number in the top-left corner of the cell
                                  Positioned(
                                    top: 6,
                                    left: 8,
                                    child: Text(
                                      inMonth ? '$dayNum' : '',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: inMonth
                                            ? Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                            : Theme.of(context).disabledColor,
                                      ),
                                    ),
                                  ),
                                  // Show dot in sqaure if item is due
                                  if (hasDue)
                                    Positioned(
                                      right: 6,
                                      bottom: 6,
                                      child: _Dot(
                                          count:
                                              _dueByDay[dayNum]!.length),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

// Weekday label in the calendar header row
class _Weekday extends StatelessWidget {
  const _Weekday(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(label, style: Theme.of(context).textTheme.labelMedium),
      ),
    );
  }
}

// This determines if 1 or more items are due each day and changes between dot or badge with number
class _Dot extends StatelessWidget {
  const _Dot({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 1) {
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          shape: BoxShape.circle,
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onPrimary,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// Month Name List for Header
const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December'
];
