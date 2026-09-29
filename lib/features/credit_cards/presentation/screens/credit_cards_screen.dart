import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_button.dart';
import 'package:mysphere/core/widgets/app_card.dart';
import 'package:mysphere/core/widgets/app_chip.dart';
import 'package:mysphere/core/widgets/app_section_header.dart';
import 'package:mysphere/core/widgets/app_stagger.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/bank_brand_picker.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_deck.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_plastic.dart';

class CreditCardsScreen extends ConsumerWidget {
  const CreditCardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(creditCardsOverviewProvider);
    final money = ref.watch(currencyFormatterProvider);
    final symbol = ref.watch(currencySymbolProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Credit Cards'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
          tooltip: 'Back',
        ),
      ),
      body: SafeArea(
        child: AppPageWidth(
          child: Column(
            children: [
              Expanded(
                child: AppAsyncView<CreditCardsOverview>(
                  value: overview,
                  errorTitle: 'Could not load your cards',
                  onRetry: () => ref.invalidate(creditCardsOverviewProvider),
                  skeleton: const AppCardSkeleton(),
                  isEmpty: (data) => data.cards.isEmpty,
                  empty: AppEmptyState(
                    icon: AppIcons.creditCard,
                    title: 'No cards yet',
                    message:
                        'Add a card to track its limit, due dates and spends.',
                    actionLabel: 'Add credit card',
                    actionIcon: AppIcons.add,
                    onAction: () => showCreditCardSheet(
                      context,
                      ref,
                      currencySymbol: symbol,
                    ),
                  ),
                  data: (data) {
                    final mode = ref.watch(creditCardListModeProvider);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            0,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: _CardViewToggle(),
                          ),
                        ),
                        Expanded(
                          child: mode == CreditCardListMode.stack
                              ? _CardStack(data: data, money: money)
                              : _CardList(data: data, money: money),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            showCreditCardSheet(context, ref, currencySymbol: symbol),
        icon: const Icon(AppIcons.add),
        label: const Text('Add card'),
      ),
    );
  }
}

class _CardList extends StatelessWidget {
  const _CardList({required this.data, required this.money});

  final CreditCardsOverview data;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.scrollBottom + AppSpacing.lg,
      ),
      children: [
        _OverviewStrip(data: data, money: money),
        AppGap.xl,
        ..._groupedCards(context),
      ],
    );
  }

  List<Widget> _groupedCards(BuildContext context) {
    final due = data.views
        .where((v) => v.card.billState == CreditCardBillState.due)
        .toList();
    final paid = data.views
        .where((v) => v.card.billState == CreditCardBillState.paid)
        .toList();
    final none = data.views
        .where((v) => v.card.billState == CreditCardBillState.none)
        .toList();
    final sections = <({String title, List<CreditCardView> cards})>[
      if (due.isNotEmpty) (title: 'Due', cards: due),
      if (paid.isNotEmpty) (title: 'Paid', cards: paid),
      if (none.isNotEmpty) (title: 'No due', cards: none),
    ];

    final out = <Widget>[];
    var stagger = 0;
    for (final section in sections) {
      out
        ..add(
          AppSectionHeader(
            title: section.title,
            trailing: Text(
              '${section.cards.length}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: context.textSecondary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        )
        ..add(AppGap.sm)
        ..addAll(
          AppStagger.children([
            for (final view in section.cards)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: CreditCardPlastic(
                  view: view,
                  money: money,
                  heroTag: creditCardHeroTag(view.card.uuid),
                  onTap: () => context.push('/credit-cards/${view.card.uuid}'),
                ),
              ),
          ], startIndex: stagger),
        );
      stagger += section.cards.length;
    }
    return out;
  }
}

class _CardViewToggle extends ConsumerWidget {
  const _CardViewToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(creditCardListModeProvider);
    return SegmentedButton<CreditCardListMode>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        ),
      ),
      segments: const [
        ButtonSegment(
          value: CreditCardListMode.list,
          label: Text('List'),
          tooltip: 'Show cards in a list',
        ),
        ButtonSegment(
          value: CreditCardListMode.stack,
          label: Text('Stack'),
          tooltip: 'Show cards as a stack',
        ),
      ],
      selected: {mode},
      onSelectionChanged: (selection) {
        ref.read(creditCardListModeProvider.notifier).state = selection.first;
      },
    );
  }
}

class _CardStack extends StatelessWidget {
  const _CardStack({required this.data, required this.money});

  final CreditCardsOverview data;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.scrollBottom + AppSpacing.lg,
      ),
      children: [
        _OverviewStrip(data: data, money: money),
        AppGap.xl,
        CreditCardDeck(views: data.views, money: money),
      ],
    );
  }
}

class _OverviewStrip extends StatelessWidget {
  const _OverviewStrip({required this.data, required this.money});

  final CreditCardsOverview data;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final dueCards = data.views
        .where((v) => v.card.billState == CreditCardBillState.due)
        .toList();
    final overdueCount = dueCards.where((v) => v.card.isOverdue).length;
    final dueCaption = dueCards.isEmpty
        ? null
        : overdueCount > 0
        ? '${_cardsLabel(dueCards.length)} · overdue'
        : _cardsLabel(dueCards.length);

    // ListView children get unbounded height. Stretching the row would pass
    // infinite height into AppGap and the stat cards and crash layout.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Stat(
              label: 'Outstanding',
              value: money.formatTrim(data.totalOutstanding),
              color: context.outflowColor,
            ),
          ),
          AppGap.hSm,
          Expanded(
            child: _Stat(
              label: 'Total due',
              value: money.formatTrim(data.totalDue),
              caption: dueCaption,
              color: overdueCount > 0
                  ? context.outflowColor
                  : context.warningColor,
            ),
          ),
          AppGap.hSm,
          Expanded(
            child: _Stat(
              label: 'Available',
              value: money.formatTrim(data.totalAvailableCredit),
              color: context.inflowColor,
            ),
          ),
        ],
      ),
    );
  }
}

String _cardsLabel(int count) => count == 1 ? '1 card' : '$count cards';

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.color,
    this.caption,
  });

  final String label;
  final String value;
  final Color color;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      radius: AppRadius.md,
      elevation: AppCardElevation.flat,
      color: color.withValues(alpha: context.isDark ? 0.14 : 0.08),
      borderColor: color.withValues(alpha: 0.2),
      semanticLabel: [label, value, ?caption].join(' '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
          AppGap.xxs,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> showCreditCardSheet(
  BuildContext context,
  WidgetRef ref, {
  required String currencySymbol,
  CreditCard? existing,
}) async {
  await AppDialogManager.showBottomSheet(
    context,
    title: existing == null ? 'Add credit card' : 'Edit credit card',
    child: _CreditCardFormSheet(
      currencySymbol: currencySymbol,
      existing: existing,
    ),
  );
}

class _CreditCardFormSheet extends ConsumerStatefulWidget {
  const _CreditCardFormSheet({required this.currencySymbol, this.existing});

  final String currencySymbol;
  final CreditCard? existing;

  @override
  ConsumerState<_CreditCardFormSheet> createState() =>
      _CreditCardFormSheetState();
}

class _CreditCardFormSheetState extends ConsumerState<_CreditCardFormSheet> {
  late final TextEditingController _bank;
  late final TextEditingController _digits;
  late final TextEditingController _nickname;
  late final TextEditingController _limit;
  late final TextEditingController _outstanding;
  late final TextEditingController _dueAmount;
  late final TextEditingController _sharedPoolLimit;
  final _bankFocus = FocusNode();
  late CreditCardNetwork _network;
  late int _statementDay;
  late int _dueDay;
  var _sharedEnabled = false;
  String? _linkToCardId;
  var _saving = false;
  var _didInitSharedLink = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _bank = TextEditingController(text: e?.bankName ?? '');
    _digits = TextEditingController(text: e?.lastSixDigits ?? '');
    _nickname = TextEditingController(text: e?.nickname ?? '');
    _limit = TextEditingController(
      text: e != null && e.creditLimit > 0
          ? e.creditLimit.toStringAsFixed(0)
          : '',
    );
    _outstanding = TextEditingController(
      text: e != null ? e.outstandingBalance.toStringAsFixed(0) : '0',
    );
    _dueAmount = TextEditingController(
      text: e != null ? e.statementDueAmount.toStringAsFixed(0) : '0',
    );
    _sharedPoolLimit = TextEditingController(
      text: e != null && e.creditLimit > 0
          ? e.creditLimit.toStringAsFixed(0)
          : '',
    );
    _network = e?.network ?? CreditCardNetwork.mastercard;
    _statementDay = e?.statementDay ?? 1;
    _dueDay = e?.dueDay ?? 15;
    _sharedEnabled = e?.isShareable == true || e?.hasSharedLimit == true;
  }

  @override
  void dispose() {
    _bank.dispose();
    _digits.dispose();
    _nickname.dispose();
    _limit.dispose();
    _outstanding.dispose();
    _dueAmount.dispose();
    _sharedPoolLimit.dispose();
    _bankFocus.dispose();
    super.dispose();
  }

  void _ensureSharedLinkDefaults(
    List<CreditCard> cards,
    List<CreditLimitGroup> groups,
  ) {
    if (_didInitSharedLink || !_sharedEnabled) return;
    _didInitSharedLink = true;
    final e = widget.existing;
    String? siblingId;
    if (e?.hasSharedLimit == true) {
      for (final c in cards) {
        if (c.uuid != e!.uuid && c.limitGroupId == e.limitGroupId) {
          siblingId = c.uuid;
          break;
        }
      }
    }
    final gid = e?.limitGroupId;
    String? poolText;
    if (gid != null) {
      for (final g in groups) {
        if (g.uuid == gid) {
          poolText = g.sharedLimit.toStringAsFixed(0);
          break;
        }
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        if (siblingId != null) _linkToCardId = siblingId;
        if (poolText != null) _sharedPoolLimit.text = poolText;
      });
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final err = await ref
        .read(creditCardControllerProvider)
        .saveCard(
          existing: widget.existing,
          bankName: _bank.text,
          network: _network,
          lastSixDigits: _digits.text,
          creditLimit: double.tryParse(_limit.text.trim()) ?? 0,
          statementDay: _statementDay,
          dueDay: _dueDay,
          nickname: _nickname.text,
          outstandingBalance: double.tryParse(_outstanding.text.trim()),
          statementDueAmount: double.tryParse(_dueAmount.text.trim()),
          enableSharedLimit: _sharedEnabled,
          linkToCardId: _sharedEnabled ? _linkToCardId : null,
          sharedPoolLimit: _sharedEnabled
              ? double.tryParse(_sharedPoolLimit.text.trim())
              : null,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      await AppDialogManager.error(context, title: err);
      return;
    }
    Navigator.pop(context);
    await AppDialogManager.success(
      context,
      title: widget.existing == null ? 'Card added' : 'Card updated',
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(creditCardsProvider).valueOrNull ?? const [];
    final groups = ref.watch(creditLimitGroupsProvider).valueOrNull ?? const [];
    _ensureSharedLinkDefaults(cards, groups);

    final otherCards = cards
        .where((c) => c.uuid != widget.existing?.uuid)
        .toList();

    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Last 6 digits only. Shared limit caps linked cards together.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
              AppGap.md,
              const AppSectionHeader(title: 'Bank'),
              AppGap.xs,
              BankBrandPicker(
                selectedBankName: _bank.text,
                onSelected: (brand) => setState(() {
                  _bank.text = brand.name;
                  // A bank's own colour looks better than a leftover swatch from
                  // whichever bank was picked before.
                  _bankFocus.unfocus();
                }),
                onOtherSelected: () {
                  setState(() => _bank.clear());
                  _bankFocus.requestFocus();
                },
              ),
              AppGap.xs,
              AppTextField(
                controller: _bank,
                focusNode: _bankFocus,
                labelText: 'Bank name',
                dense: true,
                textCapitalization: TextCapitalization.words,
                helperText: _bankHelper(),
                onChanged: (_) => setState(() {}),
              ),
              AppGap.sm,
              AppTextField(
                controller: _nickname,
                labelText: 'Nickname (optional)',
                hintText: 'e.g. Axis Ace',
                dense: true,
                textCapitalization: TextCapitalization.words,
              ),
              AppGap.sm,
              AppTextField(
                controller: _digits,
                labelText: 'Last 6 digits',
                hintText: '123456',
                dense: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (_) => setState(() {}),
              ),
              AppGap.md,
              const AppSectionHeader(title: 'Network'),
              AppGap.xs,
              NetworkBrandPicker(
                selected: _network,
                onSelected: (n) => setState(() => _network = n),
              ),
              AppGap.md,
              AppTextField(
                controller: _limit,
                labelText: 'Card limit',
                prefixText: '${widget.currencySymbol} ',
                variant: AppTextFieldVariant.amount,
                dense: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
              ),
              AppGap.sm,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _outstanding,
                      labelText: 'Outstanding now',
                      prefixText: '${widget.currencySymbol} ',
                      variant: AppTextFieldVariant.amount,
                      dense: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                  ),
                  AppGap.hSm,
                  Expanded(
                    child: AppTextField(
                      controller: _dueAmount,
                      labelText: 'Bill / statement due',
                      prefixText: '${widget.currencySymbol} ',
                      variant: AppTextFieldVariant.amount,
                      dense: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                  ),
                ],
              ),
              AppGap.md,
              Row(
                children: [
                  Expanded(
                    child: _DayPicker(
                      label: 'Statement day',
                      value: _statementDay,
                      onChanged: (v) => setState(() => _statementDay = v),
                    ),
                  ),
                  AppGap.hSm,
                  Expanded(
                    child: _DayPicker(
                      label: 'Due day',
                      value: _dueDay,
                      onChanged: (v) => setState(() => _dueDay = v),
                    ),
                  ),
                ],
              ),
              AppGap.sm,
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Shared limit'),
                subtitle: Text(
                  otherCards.isEmpty
                      ? 'Mark shareable until another card is added'
                      : 'Link another card or leave unmapped',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                value: _sharedEnabled,
                onChanged: (v) => setState(() {
                  _sharedEnabled = v;
                  if (!v) {
                    _linkToCardId = null;
                  } else if (_sharedPoolLimit.text.isEmpty &&
                      _limit.text.trim().isNotEmpty) {
                    _sharedPoolLimit.text = _limit.text.trim();
                  }
                }),
              ),
              if (_sharedEnabled) ...[
                AppTextField(
                  controller: _sharedPoolLimit,
                  labelText: 'Shared pool limit',
                  prefixText: '${widget.currencySymbol} ',
                  variant: AppTextFieldVariant.amount,
                  dense: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                ),
                AppGap.sm,
                const AppSectionHeader(title: 'Link with'),
                AppGap.xs,
                if (otherCards.isEmpty)
                  Text(
                    'No other cards yet.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      AppChip(
                        label: 'None',
                        selected: _linkToCardId == null,
                        onTap: () => setState(() => _linkToCardId = null),
                      ),
                      ...otherCards.map((c) {
                        return AppChip(
                          label: c.displayName,
                          selected: _linkToCardId == c.uuid,
                          onTap: () => setState(() => _linkToCardId = c.uuid),
                        );
                      }),
                    ],
                  ),
              ],
              AppGap.md,
              AppButton(
                label: widget.existing == null ? 'Save card' : 'Save changes',
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
              AppGap.xs,
            ],
          ),
        ),
      ),
    );
  }

  /// Tells the user whether the name they typed will produce a logo, so an
  /// unrecognised spelling is visible before they save.
  String? _bankHelper() {
    final typed = _bank.text.trim();
    if (typed.isEmpty) return null;
    final brand = findBankBrand(typed);
    if (brand == null) {
      return 'No logo for this bank — a monogram will be used.';
    }
    if (!brand.hasLogo) return 'Shown as a ${brand.monogram} monogram.';
    return '${brand.name} logo will be used.';
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        AppGap.xs,
        Container(
          height: AppSize.buttonHeightMd,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            border: Border.all(color: context.borderColor),
            borderRadius: AppRadius.brMd,
            color: context.fieldFillColor,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              isExpanded: true,
              borderRadius: AppRadius.brMd,
              style: Theme.of(context).textTheme.bodyMedium,
              items: [
                for (var d = 1; d <= 28; d++)
                  DropdownMenuItem(value: d, child: Text('Day $d')),
              ],
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}
