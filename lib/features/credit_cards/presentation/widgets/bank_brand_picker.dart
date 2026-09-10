import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/brand/brand_logo.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/constants/app_constants.dart';

/// Bank chooser showing real logos instead of free-text chips.
///
/// The underlying field stays free text — `CreditCard.bankName` is a string
/// and users have banks we do not know about — so this is a shortcut that
/// fills that field, not a replacement for it. Picking a tile writes the
/// brand's canonical name, which is also what makes the logo stick.
class BankBrandPicker extends StatelessWidget {
  const BankBrandPicker({
    super.key,
    required this.selectedBankName,
    required this.onSelected,
    this.onOtherSelected,
  });

  /// Current value of the bank field. Resolved through the brand matcher, so
  /// a card saved as "hdfc" still highlights HDFC Bank.
  final String selectedBankName;

  final ValueChanged<BankBrand> onSelected;

  /// Called when the user picks "Other", which clears the field and hands
  /// focus back to the text input.
  final VoidCallback? onOtherSelected;

  @override
  Widget build(BuildContext context) {
    final matched = findBankBrand(selectedBankName);
    final brands = pickerBankBrands;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            clipBehavior: Clip.none,
            itemCount: brands.length + 1,
            separatorBuilder: (_, _) => AppGap.hXs,
            itemBuilder: (context, index) {
              if (index == brands.length) {
                return _OtherTile(
                  selected:
                      selectedBankName.trim().isNotEmpty && matched == null,
                  onTap: onOtherSelected,
                );
              }
              final brand = brands[index];
              return _BrandTile(
                brand: brand,
                selected: matched?.id == brand.id,
                onTap: () => onSelected(brand),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BrandTile extends StatelessWidget {
  const _BrandTile({
    required this.brand,
    required this.selected,
    required this.onTap,
  });

  final BankBrand brand;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _TileShell(
      selected: selected,
      onTap: onTap,
      semanticLabel: brand.name,
      label: _shortLabel(brand.name),
      child: BankLogoTile(brand: brand, selected: selected),
    );
  }

  /// Tiles are one logo plate wide, so long names get shortened to the part
  /// that identifies the bank rather than being ellipsised mid-word.
  static String _shortLabel(String name) {
    const overrides = {
      'State Bank of India': 'SBI',
      'Punjab National Bank': 'PNB',
      'Union Bank of India': 'Union',
      'Standard Chartered': 'StanChart',
      'Kotak Mahindra Bank': 'Kotak',
      'AU Small Finance Bank': 'AU',
      'American Express': 'Amex',
      'Bank of Baroda': 'Baroda',
      'IDFC First Bank': 'IDFC',
    };
    final override = overrides[name];
    if (override != null) return override;
    return name.replaceAll(RegExp(r'\s*Bank$'), '');
  }
}

class _OtherTile extends StatelessWidget {
  const _OtherTile({required this.selected, this.onTap});

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _TileShell(
      selected: selected,
      onTap: onTap,
      semanticLabel: 'Other bank, type the name',
      label: 'Other',
      child: Container(
        width: AppSize.bankTileWidth,
        height: AppSize.bankTileHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.surfaceElevatedColor,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: selected ? context.inflowColor : context.borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Icon(
          Icons.edit_outlined,
          size: 18,
          color: selected ? context.inflowColor : context.textSecondary,
        ),
      ),
    );
  }
}

class _TileShell extends StatelessWidget {
  const _TileShell({
    required this.selected,
    required this.label,
    required this.semanticLabel,
    required this.child,
    this.onTap,
  });

  final bool selected;
  final String label;
  final String semanticLabel;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.brMd,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          width: AppSize.bankTileWidth + AppSpacing.sm,
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.xs,
            horizontal: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: selected ? context.accentTint : Colors.transparent,
            borderRadius: AppRadius.brMd,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: child),
              AppGap.xxs,
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: selected ? context.inflowColor : context.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Network chooser using the real network marks.
class NetworkBrandPicker extends StatelessWidget {
  const NetworkBrandPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final CreditCardNetwork selected;
  final ValueChanged<CreditCardNetwork> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: CreditCardNetwork.values.map((network) {
        final brand = networkBrandFor(network);
        final isSelected = selected == network;
        return Semantics(
          label: brand.label,
          selected: isSelected,
          button: true,
          child: InkWell(
            onTap: () => onSelected(network),
            borderRadius: AppRadius.brMd,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.standard,
              height: 46,
              constraints: const BoxConstraints(minWidth: 68),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              decoration: BoxDecoration(
                // Network marks are full-colour, so they need a light plate
                // to stay legible in dark mode too.
                color: brand.hasAsset
                    ? Colors.white
                    : context.surfaceElevatedColor,
                borderRadius: AppRadius.brMd,
                border: Border.all(
                  color: isSelected ? context.inflowColor : context.borderColor,
                  width: isSelected ? 2 : 1,
                ),
              ),
              // Row instead of the Container's `alignment`, which would make
              // the tile expand to the full width of the Wrap.
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: brand.hasAsset
                        ? NetworkLogo(network: network, scale: 0.85)
                        : Text(
                            brand.label,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: isSelected
                                      ? context.inflowColor
                                      : context.textSecondary,
                                ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
