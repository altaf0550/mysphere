import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/emi_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

class EmiSetupInitial {
  const EmiSetupInitial({
    this.mode = EmiCalcMode.fromTotal,
    this.totalAmount,
    this.monthlyEmi,
    this.installments,
    this.startDate,
    this.adjustmentKind = EmiAdjustmentKind.none,
    this.adjustmentAmount = 0,
  });

  final EmiCalcMode mode;
  final double? totalAmount;
  final double? monthlyEmi;
  final int? installments;
  final DateTime? startDate;
  final EmiAdjustmentKind adjustmentKind;
  final double adjustmentAmount;

  factory EmiSetupInitial.fromRecord(LendRecord record) {
    final count = record.totalInstallments ?? 0;
    final monthly = record.monthlyEmiAmount ?? 0;
    final firstAmount =
        record.installments.isNotEmpty ? record.installments.first.baseEmi : monthly;
    final adjustment = firstAmount - monthly;

    EmiAdjustmentKind kind = EmiAdjustmentKind.none;
    var adjustmentAmount = 0.0;
    if (adjustment.abs() >= 0.01) {
      kind =
          adjustment > 0 ? EmiAdjustmentKind.charge : EmiAdjustmentKind.discount;
      adjustmentAmount = adjustment.abs();
    }

    return EmiSetupInitial(
      mode: EmiCalcMode.fromMonthlyEmi,
      totalAmount: record.totalAmount,
      monthlyEmi: monthly,
      installments: count,
      startDate: record.date,
      adjustmentKind: kind,
      adjustmentAmount: adjustmentAmount,
    );
  }
}

class EmiSetupSection extends StatefulWidget {
  const EmiSetupSection({
    super.key,
    required this.currencySymbol,
    required this.onResultChanged,
    this.initial,
    this.startDateLabel = 'Taken date',
  });

  final String currencySymbol;
  final ValueChanged<EmiSetupResult?> onResultChanged;
  final EmiSetupInitial? initial;
  final String startDateLabel;

  @override
  State<EmiSetupSection> createState() => EmiSetupSectionState();
}

class EmiSetupSectionState extends State<EmiSetupSection> {
  late EmiCalcMode _mode;
  late EmiAdjustmentKind _adjustmentKind;
  late DateTime _startDate;

  late final TextEditingController _primaryController;
  late final TextEditingController _installmentsController;
  late final TextEditingController _adjustmentController;

  EmiSetupResult? _result;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _mode = initial?.mode ?? EmiCalcMode.fromTotal;
    _adjustmentKind = initial?.adjustmentKind ?? EmiAdjustmentKind.none;
    _startDate = initial?.startDate ?? DateTime.now();

    final primary = _mode == EmiCalcMode.fromTotal
        ? (initial?.totalAmount ?? initial?.monthlyEmi)
        : initial?.monthlyEmi;
    _primaryController = TextEditingController(
      text: primary != null ? formatEmiAmount(primary) : '',
    );
    _installmentsController = TextEditingController(
      text: initial?.installments?.toString() ?? '',
    );
    _adjustmentController = TextEditingController(
      text: initial?.adjustmentAmount != null && initial!.adjustmentAmount > 0
          ? formatEmiAmount(initial.adjustmentAmount)
          : '',
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _recalculate());
  }

  @override
  void dispose() {
    _primaryController.dispose();
    _installmentsController.dispose();
    _adjustmentController.dispose();
    super.dispose();
  }

  DateTime get startDate => _startDate;

  EmiSetupResult? get result => _result;

  void _recalculate() {
    final primary = double.tryParse(_primaryController.text.trim()) ?? 0;
    final count = int.tryParse(_installmentsController.text.trim()) ?? 0;
    final adjustment =
        double.tryParse(_adjustmentController.text.trim()) ?? 0;

    final next = calculateEmiSetup(
      EmiSetupInput(
        mode: _mode,
        primaryAmount: primary,
        installments: count,
        adjustmentKind: _adjustmentKind,
        adjustmentAmount: adjustment,
      ),
    );
    setState(() => _result = next);
    widget.onResultChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EMI Calculator',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        SegmentedButton<EmiCalcMode>(
          segments: const [
            ButtonSegment(
              value: EmiCalcMode.fromTotal,
              label: Text('From Total'),
            ),
            ButtonSegment(
              value: EmiCalcMode.fromMonthlyEmi,
              label: Text('From EMI'),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (selection) {
            final newMode = selection.first;
            if (newMode == _mode) return;

            final current = _result;
            if (current != null) {
              if (newMode == EmiCalcMode.fromTotal) {
                _primaryController.text =
                    formatEmiAmount(current.baseSubtotal);
              } else {
                _primaryController.text =
                    formatEmiAmount(current.monthlyEmi);
              }
            }

            setState(() => _mode = newMode);
            _recalculate();
          },
          style: _segmentStyle(context, context.emiColor),
        ),
        const SizedBox(height: 12),
        _DatePickerTile(
          label: widget.startDateLabel,
          date: _startDate,
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _startDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
            );
            if (picked != null) {
              setState(() => _startDate = picked);
            }
          },
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _installmentsController,
          keyboardType: TextInputType.number,
          labelText: 'Number of EMIs',
          icon: AppIcons.calendar,
          onChanged: (_) => _recalculate(),
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _primaryController,
          variant: AppTextFieldVariant.amount,
          labelText: _mode == EmiCalcMode.fromTotal
              ? 'Total Amount'
              : 'Monthly EMI',
          prefixText: '${widget.currencySymbol} ',
          icon: _mode == EmiCalcMode.fromTotal ? AppIcons.coins : AppIcons.emi,
          onChanged: (_) => _recalculate(),
        ),
        const SizedBox(height: 12),
        Text(
          'Optional Adjustment',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.textSecondary,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<EmiAdjustmentKind>(
          segments: const [
            ButtonSegment(value: EmiAdjustmentKind.none, label: Text('None')),
            ButtonSegment(
              value: EmiAdjustmentKind.charge,
              label: Text('Charge'),
            ),
            ButtonSegment(
              value: EmiAdjustmentKind.discount,
              label: Text('Discount'),
            ),
          ],
          selected: {_adjustmentKind},
          onSelectionChanged: (selection) {
            setState(() => _adjustmentKind = selection.first);
            _recalculate();
          },
          style: _segmentStyle(context, context.warningColor),
        ),
        if (_adjustmentKind != EmiAdjustmentKind.none) ...[
          const SizedBox(height: 12),
          AppTextField(
            controller: _adjustmentController,
            variant: AppTextFieldVariant.amount,
            labelText: _adjustmentKind == EmiAdjustmentKind.charge
                ? 'Extra Charge'
                : 'Discount Amount',
            prefixText: '${widget.currencySymbol} ',
            icon: _adjustmentKind == EmiAdjustmentKind.charge
                ? Icons.add_circle_outline
                : Icons.remove_circle_outline,
            onChanged: (_) => _recalculate(),
          ),
        ],
        if (_result != null) ...[
          const SizedBox(height: 14),
          _SummaryCard(
            result: _result!,
            currencySymbol: widget.currencySymbol,
          ),
        ],
      ],
    );
  }

  ButtonStyle _segmentStyle(BuildContext context, Color accent) {
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return accent.withValues(alpha: 0.15);
        }
        return null;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return accent;
        return context.textSecondary;
      }),
      side: WidgetStatePropertyAll(BorderSide(color: context.borderColor)),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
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
            Icon(AppIcons.calendar, size: 18, color: context.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: context.textSecondary),
                  ),
                  Text(
                    AppDateUtils.full(date),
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
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.result,
    required this.currencySymbol,
  });

  final EmiSetupResult result;
  final String currencySymbol;

  String _fmt(double value) {
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return '$currencySymbol$text';
  }

  @override
  Widget build(BuildContext context) {
    final firstDiffers = result.installmentAmounts.isNotEmpty &&
        result.installmentAmounts.first != result.monthlyEmi;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.emiColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.emiColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Calculated Summary',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: context.emiColor,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            label: result.mode == EmiCalcMode.fromTotal
                ? 'Base Total'
                : 'EMI × Count',
            value: _fmt(result.baseSubtotal),
          ),
          if (result.signedAdjustment != 0) ...[
            _SummaryRow(
              label: result.signedAdjustment > 0 ? 'Extra Charge' : 'Discount',
              value: _fmt(result.signedAdjustment.abs()),
              valueColor: result.signedAdjustment > 0
                  ? context.outflowColor
                  : context.inflowColor,
              prefix: result.signedAdjustment > 0 ? '+' : '−',
            ),
          ],
          const Divider(height: 20),
          _SummaryRow(
            label: 'Total to Repay',
            value: _fmt(result.totalAmount),
            bold: true,
          ),
          _SummaryRow(
            label: 'Monthly EMI',
            value: _fmt(result.monthlyEmi),
            bold: true,
            valueColor: context.emiColor,
          ),
          if (firstDiffers)
            Text(
              'First EMI: ${_fmt(result.installmentAmounts.first)} (includes charge/discount)',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
    this.prefix,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          Text(
            '${prefix ?? ''}$value',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  color: valueColor,
                ),
          ),
        ],
      ),
    );
  }
}
