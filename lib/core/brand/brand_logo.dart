import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/constants/app_constants.dart';

/// A card network mark, sized to its own optical height so Visa and Amex look
/// balanced next to each other despite their very different proportions.
class NetworkLogo extends StatelessWidget {
  const NetworkLogo({
    super.key,
    required this.network,
    this.onDark = false,
    this.scale = 1.0,
    this.semanticsLabel,
  });

  final CreditCardNetwork network;

  /// Selects the reverse mark, for card faces and dark surfaces.
  final bool onDark;

  /// Multiplies the brand's optical height.
  final double scale;

  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final brand = networkBrandFor(network);
    final asset = brand.assetFor(onDark: onDark);
    final height = brand.logoHeight * scale;
    final label = semanticsLabel ?? brand.label;

    if (asset == null) {
      // `CreditCardNetwork.other` has no mark, so the label stands in for it.
      return Text(
        brand.label.toUpperCase(),
        semanticsLabel: label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: onDark
              ? Colors.white.withValues(alpha: 0.85)
              : context.textSecondary,
          letterSpacing: 1.2,
        ),
      );
    }

    return SvgPicture.asset(
      asset,
      height: height,
      semanticsLabel: label,
      // Height alone drives the size; the intrinsic aspect ratio does the rest.
      fit: BoxFit.contain,
      placeholderBuilder: (_) => SizedBox(height: height, width: height * 2),
    );
  }
}

/// A bank's mark on a white plate.
///
/// Bank logos are full-colour and many are dark-on-transparent or
/// white-text-in-a-coloured-box, so neither drawing them straight onto a card
/// gradient nor knocking them out to white works for all of them. A white
/// plate is the one treatment that stays legible for every brand, and it reads
/// as a deliberate issuer badge rather than a workaround.
class BankLogoPlate extends StatelessWidget {
  const BankLogoPlate({
    super.key,
    required this.brand,
    this.height = 26,
    this.maxWidth = 104,
  });

  final BankBrand brand;
  final double height;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!brand.hasLogo) {
      return _MonogramPlate(brand: brand, height: height);
    }

    return Container(
      height: height,
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.sm - 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: SvgPicture.asset(
        brand.logoAsset!,
        fit: BoxFit.contain,
        semanticsLabel: brand.name,
      ),
    );
  }
}

/// Monogram version of the plate, for banks with no logo asset. Uses the
/// brand's own colour so it still reads as that bank.
class _MonogramPlate extends StatelessWidget {
  const _MonogramPlate({required this.brand, required this.height});

  final BankBrand brand;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.sm - 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      // A Row rather than the Container's own `alignment`: a Container with an
      // alignment expands to fill its parent, which stretched the plate across
      // the whole card.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            brand.monogram,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: brand.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bank tile for pickers and list rows on normal app surfaces.
///
/// Landscape rather than square: almost every Indian bank mark is a wordmark
/// with a 3:1 or wider aspect, and fitting one into a square shrinks it to an
/// illegible sliver. Falls back to the brand monogram when there is no asset.
class BankLogoTile extends StatelessWidget {
  const BankLogoTile({
    super.key,
    required this.brand,
    this.width = AppSize.bankTileWidth,
    this.height = AppSize.bankTileHeight,
    this.selected = false,
  });

  final BankBrand brand;
  final double width;
  final double height;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.sm);

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        // A white plate for both cases: bank marks are full-colour and many are
        // dark-on-transparent, so this is the one background that keeps every
        // brand legible in either theme.
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(
          color: selected ? brand.primary : context.borderColor,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: brand.hasLogo
          ? SvgPicture.asset(
              brand.logoAsset!,
              fit: BoxFit.contain,
              semanticsLabel: brand.name,
            )
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                brand.monogram,
                semanticsLabel: brand.name,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: brand.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  height: 1,
                ),
              ),
            ),
    );
  }
}
