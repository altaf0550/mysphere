import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';

Future<DateTime?> showMonthYearPicker({
  required BuildContext context,
  required DateTime initialMonth,
  required DateTime firstDate,
  required DateTime lastDate,

  /// When set, only these year-months (and the current month) can be picked.
  Set<DateTime>? availableMonths,
}) {
  return AppDialogManager.showBottomSheet<DateTime>(
    context,
    title: 'Select month',
    child: _MonthYearPickerSheet(
      initialMonth: DateTime(initialMonth.year, initialMonth.month),
      firstDate: DateTime(firstDate.year, firstDate.month),
      lastDate: DateTime(lastDate.year, lastDate.month),
      availableMonths: availableMonths
          ?.map((m) => DateTime(m.year, m.month))
          .toSet(),
    ),
  );
}

class _MonthYearPickerSheet extends StatefulWidget {
  const _MonthYearPickerSheet({
    required this.initialMonth,
    required this.firstDate,
    required this.lastDate,
    this.availableMonths,
  });

  final DateTime initialMonth;
  final DateTime firstDate;
  final DateTime lastDate;
  final Set<DateTime>? availableMonths;

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initialMonth.year.clamp(
      widget.firstDate.year,
      widget.lastDate.year,
    );
  }

  bool _isMonthEnabled(int month) {
    final value = DateTime(_year, month);
    final first = DateTime(widget.firstDate.year, widget.firstDate.month);
    final last = DateTime(widget.lastDate.year, widget.lastDate.month);
    if (value.isBefore(first) || value.isAfter(last)) return false;
    final available = widget.availableMonths;
    if (available == null || available.isEmpty) return true;
    final now = DateTime.now();
    if (value.year == now.year && value.month == now.month) return true;
    return available.contains(value);
  }

  Set<int> get _yearsWithData {
    final available = widget.availableMonths;
    if (available == null || available.isEmpty) {
      return {
        for (var y = widget.firstDate.year; y <= widget.lastDate.year; y++) y,
      };
    }
    final years = available.map((m) => m.year).toSet();
    years.add(DateTime.now().year);
    return years;
  }

  @override
  Widget build(BuildContext context) {
    final years = _yearsWithData.toList()..sort();
    final canPrev = years.any((y) => y < _year);
    final canNext = years.any((y) => y > _year);
    final now = DateTime.now();
    final accent = context.portfolioColor;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: canPrev
                    ? () => setState(() {
                        _year = years.lastWhere((y) => y < _year);
                      })
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: canNext
                    ? () => setState(() {
                        _year = years.firstWhere((y) => y > _year);
                      })
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _LegendDot(color: accent, label: 'Selected'),
              const SizedBox(width: 14),
              _LegendDot(
                color: context.inflowColor,
                label: 'Current month',
                outlined: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.7,
            ),
            itemBuilder: (context, index) {
              final month = index + 1;
              final enabled = _isMonthEnabled(month);
              final selected =
                  widget.initialMonth.year == _year &&
                  widget.initialMonth.month == month;
              final isCurrent = now.year == _year && now.month == month;

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: enabled
                      ? () => Navigator.pop(context, DateTime(_year, month))
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? accent.withValues(alpha: 0.14)
                          : isCurrent
                          ? context.inflowColor.withValues(alpha: 0.08)
                          : context.surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? accent.withValues(alpha: 0.5)
                            : isCurrent
                            ? context.inflowColor.withValues(alpha: 0.55)
                            : context.borderColor,
                        width: selected || isCurrent ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _monthNames[index],
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: !enabled
                                    ? context.textSecondary.withValues(
                                        alpha: 0.35,
                                      )
                                    : selected
                                    ? accent
                                    : isCurrent
                                    ? context.inflowColor
                                    : context.textPrimary,
                                fontWeight: selected || isCurrent
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Now',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: selected
                                      ? accent
                                      : context.inflowColor,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.outlined = false,
  });

  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: outlined ? color.withValues(alpha: 0.12) : color,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
        ),
      ],
    );
  }
}
