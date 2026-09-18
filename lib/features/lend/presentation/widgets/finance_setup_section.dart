import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';

class FinanceSetupSection extends StatefulWidget {
  const FinanceSetupSection({
    super.key,
    required this.currencySymbol,
    required this.onChanged,
    this.initialPrincipal,
    this.initialRatePerHundred,
    this.initialTenureMonths,
    this.initialStyle = FinanceRepaymentStyle.reducingBalance,
    this.initialStartDate,
    this.startDateLabel = 'Taken date',
  });

  final String currencySymbol;
  final ValueChanged<FinanceSetupResult?> onChanged;
  final double? initialPrincipal;
  final double? initialRatePerHundred;
  final int? initialTenureMonths;
  final FinanceRepaymentStyle initialStyle;
  final DateTime? initialStartDate;
  final String startDateLabel;

  @override
  State<FinanceSetupSection> createState() => FinanceSetupSectionState();
}

class FinanceSetupSectionState extends State<FinanceSetupSection> {
  late final TextEditingController _principalController;
  late final TextEditingController _rateController;
  late final TextEditingController _yearsController;
  late final TextEditingController _monthsController;
  late DateTime _startDate;
  late FinanceRepaymentStyle _style;
  FinanceSetupResult? _result;

  @override
  void initState() {
    super.initState();
    _principalController = TextEditingController(
      text: _fmt(widget.initialPrincipal),
    );
    _rateController = TextEditingController(
      text: _fmt(widget.initialRatePerHundred),
    );
    final totalMonths = widget.initialTenureMonths ?? 0;
    _yearsController = TextEditingController(
      text: totalMonths > 11 ? (totalMonths ~/ 12).toString() : '',
    );
    _monthsController = TextEditingController(
      text: totalMonths % 12 == 0 ? '' : (totalMonths % 12).toString(),
    );
    _startDate = widget.initialStartDate ?? DateTime.now();
    _style = widget.initialStyle;
    WidgetsBinding.instance.addPostFrameCallback((_) => _recalculate());
  }

  @override
  void dispose() {
    _principalController.dispose();
    _rateController.dispose();
    _yearsController.dispose();
    _monthsController.dispose();
    super.dispose();
  }

  DateTime get startDate => _startDate;
  FinanceSetupResult? get result => _result;
  bool get isLegacyScheduleStyle =>
      _style != FinanceRepaymentStyle.reducingBalance;

  int? get tenureMonthsOrNull {
    final years = int.tryParse(_yearsController.text.trim()) ?? 0;
    final months = int.tryParse(_monthsController.text.trim()) ?? 0;
    final total = (years * 12) + months;
    return total > 0 ? total : null;
  }

  void _recalculate() {
    final principal = double.tryParse(_principalController.text.trim()) ?? 0;
    final rate = double.tryParse(_rateController.text.trim()) ?? 0;
    final next = calculateFinanceSetup(
      principalAmount: principal,
      ratePerHundredPerMonth: rate,
      tenureMonths: tenureMonthsOrNull,
      style: _style,
      startDate: _startDate,
    );
    setState(() => _result = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Finance Setup',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _principalController,
          variant: AppTextFieldVariant.amount,
          labelText: 'Principal Amount',
          prefixText: '${widget.currencySymbol} ',
          icon: Icons.account_balance_wallet_outlined,
          onChanged: (_) => _recalculate(),
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _rateController,
          variant: AppTextFieldVariant.amount,
          labelText: 'Interest Per ₹100 / Month',
          hintText: '1, 1.5, 2',
          icon: Icons.percent,
          onChanged: (_) => _recalculate(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: _yearsController,
                keyboardType: TextInputType.number,
                labelText: 'Years',
                hintText: 'Expected',
                icon: Icons.calendar_today_outlined,
                onChanged: (_) => _recalculate(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppTextField(
                controller: _monthsController,
                keyboardType: TextInputType.number,
                labelText: 'Months',
                hintText: 'Expected',
                icon: Icons.calendar_month_outlined,
                onChanged: (_) => _recalculate(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          isLegacyScheduleStyle
              ? 'Tenure is required for this older monthly schedule.'
              : 'Optional expected length — not a due date. Leave blank if the loan runs until principal is paid. Interest is calculated on remaining principal until then.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.textSecondary,
            height: 1.35,
          ),
        ),
        if (!isLegacyScheduleStyle && tenureMonthsOrNull != null) ...[
          const SizedBox(height: 6),
          Text(
            'Expected end ${AppDateUtils.full(financeAddMonths(_startDate, tenureMonthsOrNull!))}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (isLegacyScheduleStyle) ...[
          const SizedBox(height: 12),
          Text(
            'This record uses a monthly installment schedule. New finance uses reducing balance (interest first, then principal).',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.warningColor,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _startDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (picked != null) {
              setState(() => _startDate = picked);
              _recalculate();
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Icon(Icons.event_outlined, color: context.textSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.startDateLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                      Text(
                        AppDateUtils.full(_startDate),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: context.textSecondary),
              ],
            ),
          ),
        ),
        if (_result != null) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.warningColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.warningColor.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Finance Summary',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.warningColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                _summaryRow(
                  context,
                  'Monthly Interest',
                  '${widget.currencySymbol}${_fmt(_result!.monthlyInterestAmount)}',
                ),
                if (_result!.isOpenEnded)
                  _summaryRow(context, 'Tenure', 'Open-ended until settled')
                else ...[
                  _summaryRow(
                    context,
                    _result!.usesReducingBalance
                        ? 'Projected Interest'
                        : 'Total Interest',
                    '${widget.currencySymbol}${_fmt(_result!.totalInterestAmount)}',
                  ),
                  _summaryRow(
                    context,
                    _result!.usesReducingBalance
                        ? 'Projected Total'
                        : 'Total to Receive/Pay',
                    '${widget.currencySymbol}${_fmt(_result!.totalRepayableAmount)}',
                    bold: true,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  _result!.usesReducingBalance
                      ? 'Interest uses a 30-day month. A payment after 20 days charges 20/30 of a month. Cash is applied to accrued interest first, then principal.'
                      : 'Monthly interest is charged on the original principal for the tenure.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(num? value) {
    if (value == null || value == 0) return '';
    final d = value.toDouble();
    return d == d.roundToDouble() ? d.toStringAsFixed(0) : d.toStringAsFixed(2);
  }
}
