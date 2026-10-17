import 'package:flutter/widgets.dart';

/// Spacing scale. Every gap, padding and inset in the app should come from
/// here so vertical rhythm stays consistent across screens.
class AppSpacing {
  AppSpacing._();

  /// 2 — the hairline gap between a label and the value directly under it,
  /// where anything larger reads as two separate things.
  static const hair = 2.0;

  /// 4 — icon-to-label, tight badge padding.
  static const xxs = 4.0;

  /// 8 — inside a chip, between stacked label/value pairs.
  static const xs = 8.0;

  /// 12 — between related rows in a card.
  static const sm = 12.0;

  /// 16 — the default. Card padding, screen horizontal gutter.
  static const md = 16.0;

  /// 20 — between cards in a list.
  static const lg = 20.0;

  /// 24 — between sections.
  static const xl = 24.0;

  /// 32 — above a section header that follows body content.
  static const xxl = 32.0;

  /// 40 — empty-state and hero breathing room.
  static const xxxl = 40.0;

  /// Standard horizontal screen gutter.
  static const screenH = md;

  /// Bottom padding for scrollables that sit under the shell. The body paints
  /// behind the floating nav capsule, so this has to clear the pill height, the
  /// lift above the home indicator, and a little extra so the last row is not
  /// flush against the glass.
  static const scrollBottom =
      AppSize.bottomNavHeight + AppSize.bottomNavBottomPadding + AppSpacing.xl;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screenH,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(md);

  static const EdgeInsets sheetPadding = EdgeInsets.fromLTRB(lg, xs, lg, lg);

  /// Vertical gap helpers, so callers write `AppGap.md` instead of a bare
  /// `SizedBox(height: 16)`.
  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );
}

/// Corner radius scale.
class AppRadius {
  AppRadius._();

  /// 8 — badges, tiny swatches.
  static const sm = 8.0;

  /// 12 — inputs inside dense rows, small tiles.
  static const md = 12.0;

  /// 16 — the default card radius.
  static const lg = 16.0;

  /// 20 — inputs, buttons, list tiles.
  static const xl = 20.0;

  /// 24 — bottom sheets, large feature cards.
  static const xxl = 24.0;

  /// 28 — the card plastic.
  static const xxxl = 28.0;

  /// Fully rounded.
  static const pill = 999.0;

  static BorderRadius get brSm => BorderRadius.circular(sm);
  static BorderRadius get brMd => BorderRadius.circular(md);
  static BorderRadius get brLg => BorderRadius.circular(lg);
  static BorderRadius get brXl => BorderRadius.circular(xl);
  static BorderRadius get brXxl => BorderRadius.circular(xxl);
  static BorderRadius get brXxxl => BorderRadius.circular(xxxl);
  static BorderRadius get brPill => BorderRadius.circular(pill);

  /// Top-only radius, for bottom sheets.
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xxl),
  );
}

/// Fixed component sizes that more than one file needs to agree on.
class AppSize {
  AppSize._();

  /// Minimum tap target, per Material and iOS accessibility guidance.
  static const minTapTarget = 48.0;

  static const buttonHeightSm = 40.0;
  static const buttonHeightMd = 48.0;
  static const buttonHeightLg = 56.0;

  static const fieldHeight = 56.0;
  static const chipHeight = 36.0;

  /// Credit card plastic. Flatter than physical ID-1 (1.586) so a full-width
  /// face on a phone reads as a wallet card, not a tall tile.
  static const cardAspectRatio = 1.84;

  static const avatarSm = 32.0;
  static const avatarMd = 40.0;
  static const avatarLg = 56.0;

  /// Leading icon tile used by list rows across the app.
  static const iconTile = 40.0;

  /// Bank logo plate. Landscape because bank marks are wordmarks.
  static const bankTileWidth = 68.0;
  static const bankTileHeight = 32.0;

  /// The floating bottom nav bar. Both the bar and the FAB that sits above it
  /// need this number, and they have to agree.
  static const bottomNavHeight = 62.0;

  /// Gap between the nav bar and the FAB above it.
  static const bottomNavGap = 16.0;

  /// Inset from the screen edge to the floating nav bar.
  static const bottomNavInset = 20.0;

  /// Space below the nav bar, above the system inset.
  static const bottomNavBottomPadding = 12.0;

  /// Distance from the physical screen bottom to the FAB's bottom edge.
  /// Must match [AppBottomNavBar] SafeArea lift + pill height + gap.
  static double fabBottomOffset(double systemBottomInset) {
    final lift = systemBottomInset > bottomNavBottomPadding
        ? systemBottomInset
        : bottomNavBottomPadding;
    return lift + bottomNavHeight + bottomNavGap;
  }
}

/// Vertical gap widgets. Cheaper to read than `SizedBox(height: ...)` at the
/// call site and keeps the scale honest.
class AppGap {
  AppGap._();

  static const hair = SizedBox(height: AppSpacing.hair);
  static const xxs = SizedBox(height: AppSpacing.xxs);
  static const xs = SizedBox(height: AppSpacing.xs);
  static const sm = SizedBox(height: AppSpacing.sm);
  static const md = SizedBox(height: AppSpacing.md);
  static const lg = SizedBox(height: AppSpacing.lg);
  static const xl = SizedBox(height: AppSpacing.xl);
  static const xxl = SizedBox(height: AppSpacing.xxl);

  static const hHair = SizedBox(width: AppSpacing.hair);
  static const hXxs = SizedBox(width: AppSpacing.xxs);
  static const hXs = SizedBox(width: AppSpacing.xs);
  static const hSm = SizedBox(width: AppSpacing.sm);
  static const hMd = SizedBox(width: AppSpacing.md);
  static const hLg = SizedBox(width: AppSpacing.lg);
}
