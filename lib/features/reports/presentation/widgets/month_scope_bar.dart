import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/month_year_picker.dart';

class MonthScopeBar extends StatelessWidget {
  const MonthScopeBar({
    super.key,
    required this.month,
    required this.onMonthChanged,
    this.caption,
  });

  final DateTime month;
  final ValueChanged<DateTime> onMonthChanged;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => _shift(-1),
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.chevron_left_rounded,
              color: context.textSecondary,
            ),
          ),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _pick(context),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      if (caption != null)
                        Text(
                          caption!,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                      if (caption != null) const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppDateUtils.monthYear(month),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: context.portfolioColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: () => _shift(1),
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.chevron_right_rounded,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  void _shift(int delta) {
    final next = DateTime(month.year, month.month + delta);
    final min = DateTime(2020);
    final max = DateTime(DateTime.now().year + 2, 12);
    if (next.isBefore(min) || next.isAfter(max)) return;
    onMonthChanged(next);
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await showMonthYearPicker(
      context: context,
      initialMonth: month,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) {
      onMonthChanged(DateTime(picked.year, picked.month));
    }
  }
}
