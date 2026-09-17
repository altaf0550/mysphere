import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_card.dart';
import 'package:mysphere/core/widgets/app_chip.dart';
import 'package:mysphere/features/tools/domain/interest_calculator.dart';

const _principalMin = 1000.0;
const _principalMax = 2000000.0;
const _localRateMin = 0.5;
const _localRateMax = 10.0;
const _bankRateMin = 1.0;
const _bankRateMax = 24.0;
const _monthsMin = 1;
const _monthsMax = 60;

class InterestCalculatorScreen extends ConsumerStatefulWidget {
  const InterestCalculatorScreen({super.key});

  @override
  ConsumerState<InterestCalculatorScreen> createState() =>
      _InterestCalculatorScreenState();
}

class _InterestCalculatorScreenState
    extends ConsumerState<InterestCalculatorScreen> {
  late final TextEditingController _principalController;
  late final TextEditingController _rateController;
  late final TextEditingController _monthsController;

  double _principal = 100000;
  double _rate = 3;
  int _months = 6;
  InterestRateKind _rateKind = InterestRateKind.rupeePerHundred;

  @override
  void initState() {
    super.initState();
    _principalController = TextEditingController(text: '100000');
    _rateController = TextEditingController(text: '3');
    _monthsController = TextEditingController(text: '6');
  }

  @override
  void dispose() {
    _principalController.dispose();
    _rateController.dispose();
    _monthsController.dispose();
    super.dispose();
  }

  DateTime get _start {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get _end =>
      DateTime(_start.year, _start.month + _months, _start.day);

  InterestQuote get _quote => calculateInterest(
    InterestCalculationInput(
      principal: _principal,
      startDate: _start,
      endDate: _end,
      rateKind: _rateKind,
      rate: _rate,
      method: InterestMethod.simple,
    ),
  );

  void _setPrincipal(double value) {
    final next = value < 0 ? 0.0 : value;
    _principal = next;
    final text = next == next.roundToDouble()
        ? next.toStringAsFixed(0)
        : next.toStringAsFixed(2);
    if (_principalController.text != text) {
      _principalController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    setState(() {});
  }

  void _setRate(double value) {
    final next = value < 0 ? 0.0 : value;
    _rate = next;
    final text = next == next.roundToDouble()
        ? next.toStringAsFixed(0)
        : next.toStringAsFixed(1);
    if (_rateController.text != text) {
      _rateController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    setState(() {});
  }

  void _setMonths(int value) {
    final next = value.clamp(_monthsMin, _monthsMax);
    _months = next;
    final text = '$next';
    if (_monthsController.text != text) {
      _monthsController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    setState(() {});
  }

  void _switchRateKind(InterestRateKind kind) {
    if (kind == _rateKind) return;
    _rateKind = kind;
    _setRate(kind == InterestRateKind.rupeePerHundred ? 3 : 8);
  }

  void _reset() {
    _rateKind = InterestRateKind.rupeePerHundred;
    _setPrincipal(100000);
    _setRate(3);
    _setMonths(6);
  }

  @override
  Widget build(BuildContext context) {
    final money = ref.watch(currencyFormatterProvider);
    final quote = _quote;
    final isLocal = _rateKind == InterestRateKind.rupeePerHundred;
    final rateMin = isLocal ? _localRateMin : _bankRateMin;
    final rateMax = isLocal ? _localRateMax : _bankRateMax;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simple interest'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
          tooltip: 'Back',
        ),
        actions: [
          IconButton(
            tooltip: 'Reset',
            onPressed: _reset,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: AppPageWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.scrollBottom,
            ),
            children: [
              AppCard(
                radius: AppRadius.xxl,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SliderBlock(
                      label: 'Principal amount',
                      value: _ValueBox(
                        controller: _principalController,
                        prefix: '${AppConstants.currencySymbol} ',
                        semanticLabel: 'Principal amount',
                        onChanged: (raw) {
                          _principal = double.tryParse(raw) ?? 0;
                          setState(() {});
                        },
                      ),
                      min: _principalMin,
                      max: _principalMax,
                      valueNum: _principal.clamp(_principalMin, _principalMax),
                      divisions: ((_principalMax - _principalMin) / 1000)
                          .round(),
                      onChanged: (v) =>
                          _setPrincipal((v / 1000).round() * 1000),
                    ),
                    AppGap.xl,
                    _SliderBlock(
                      label: isLocal
                          ? 'Rate of interest'
                          : 'Rate of interest (p.a.)',
                      value: _ValueBox(
                        controller: _rateController,
                        prefix: isLocal
                            ? '${AppConstants.currencySymbol} '
                            : null,
                        suffix: isLocal ? '/100' : '%',
                        semanticLabel: 'Interest rate',
                        onChanged: (raw) {
                          _rate = double.tryParse(raw) ?? 0;
                          setState(() {});
                        },
                      ),
                      min: rateMin,
                      max: rateMax,
                      valueNum: _rate.clamp(rateMin, rateMax),
                      divisions: ((rateMax - rateMin) / 0.5).round(),
                      onChanged: (v) => _setRate((v * 2).round() / 2),
                    ),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        AppChip(
                          dense: true,
                          label: 'Local ₹',
                          selected: isLocal,
                          onTap: () =>
                              _switchRateKind(InterestRateKind.rupeePerHundred),
                        ),
                        AppChip(
                          dense: true,
                          label: 'Bank %',
                          selected: !isLocal,
                          onTap: () =>
                              _switchRateKind(InterestRateKind.percentPerAnnum),
                        ),
                      ],
                    ),
                    AppGap.xs,
                    Text(
                      quote.rateExplanation,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    AppGap.xl,
                    _SliderBlock(
                      label: 'Time period',
                      value: _ValueBox(
                        controller: _monthsController,
                        suffix: ' mo',
                        semanticLabel: 'Time period in months',
                        onChanged: (raw) {
                          final parsed = int.tryParse(raw);
                          if (parsed == null) return;
                          _months = parsed.clamp(_monthsMin, _monthsMax);
                          setState(() {});
                        },
                      ),
                      min: _monthsMin.toDouble(),
                      max: _monthsMax.toDouble(),
                      valueNum: _months.toDouble(),
                      divisions: _monthsMax - _monthsMin,
                      onChanged: (v) => _setMonths(v.round()),
                    ),
                    AppGap.xs,
                    Text(
                      '${AppDateUtils.full(_start)}  →  ${AppDateUtils.full(_end)}'
                      '  ·  ${quote.chargedPeriodLabel}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    AppGap.xxl,
                    _ResultVisual(quote: quote, money: money),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SliderBlock extends StatelessWidget {
  const _SliderBlock({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueNum,
    required this.onChanged,
    this.divisions,
  });

  final String label;
  final Widget value;
  final double min;
  final double max;
  final double valueNum;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: context.textSecondary),
              ),
            ),
            value,
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: context.inflowColor,
            inactiveTrackColor: context.borderColor,
            thumbColor: context.surfaceElevatedColor,
            overlayColor: context.inflowColor.withValues(alpha: 0.12),
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 10,
              elevation: 2,
              pressedElevation: 4,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            min: min,
            max: max,
            divisions: divisions,
            value: valueNum,
            label: null,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _ValueBox extends StatelessWidget {
  const _ValueBox({
    required this.controller,
    required this.onChanged,
    required this.semanticLabel,
    this.prefix,
    this.suffix,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String semanticLabel;
  final String? prefix;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final accent = context.inflowColor;
    return Semantics(
      textField: true,
      label: semanticLabel,
      child: Container(
        constraints: const BoxConstraints(minWidth: 88),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: context.isDark ? 0.18 : 0.12),
          borderRadius: AppRadius.brMd,
        ),
        child: IntrinsicWidth(
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              prefixText: prefix,
              suffixText: suffix,
              prefixStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
              suffixStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}

class _ResultVisual extends StatelessWidget {
  const _ResultVisual({required this.quote, required this.money});

  final InterestQuote quote;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final principal = quote.principal;
    final interest = quote.interest;
    final total = quote.payable;
    final principalColor = context.inflowColor.withValues(
      alpha: context.isDark ? 0.28 : 0.18,
    );
    final interestColor = context.inflowColor;
    final hasInterest = interest > 0.005;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _LegendDot(color: principalColor, label: 'Principal amount'),
            AppGap.hMd,
            _LegendDot(color: interestColor, label: 'Total interest'),
          ],
        ),
        AppGap.lg,
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              sectionsSpace: 0,
              centerSpaceRadius: 58,
              startDegreeOffset: -90,
              sections: [
                PieChartSectionData(
                  value: principal > 0 ? principal : 1,
                  color: principalColor,
                  radius: 28,
                  showTitle: false,
                ),
                PieChartSectionData(
                  value: hasInterest ? interest : 0.0001,
                  color: interestColor,
                  radius: 28,
                  showTitle: false,
                ),
              ],
            ),
          ),
        ),
        AppGap.xl,
        _SummaryRow(label: 'Principal amount', value: money.format(principal)),
        _SummaryRow(label: 'Total interest', value: money.format(interest)),
        _SummaryRow(
          label: 'Total amount',
          value: money.format(total),
          emphasize: true,
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        AppGap.hXxs,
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.textSecondary,
                fontWeight: emphasize ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
