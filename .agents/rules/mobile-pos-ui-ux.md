# Mobile-First POS UI, Ergonomics & Visual Craft

Design and UI standards for **redneck_pos**, prioritizing fast one-handed smartphone operation for UMKM F&B staff while staying adaptable for future Tablet/Desktop layouts.

## 1. Mobile-First POS Ergonomics
- **Portrait Smartphone Priority**: Design primary cashier flows for portrait mobile screens first (catalog browsing, variant/modifier bottom sheets, sticky bottom cart bar, quick tender checkout). Keep layouts responsive via `LayoutBuilder` where practical for future tablet split-pane expansion.
- **Thumb-Zone & Fast Tap Targets**: Ensure all interactive controls (menu cards, `+`/`-` quantity steppers, payment keys, action buttons) have a minimum touch target of `48x48` dp with clear visual feedback (`InkWell` / haptic-friendly spacing).
- **Overflow Prevention**: Always guard screens with `SafeArea`, `Expanded` / `Flexible`, and scrollable containers (`ListView`, `CustomScrollView`, `SingleChildScrollView`) so layouts never overflow on small Android screens, high font-scale settings, or when the soft keyboard opens.
- **Flexible Dine-in & Takeaway UX**: Support both immediate **Pay-First** checkout and **Open Bill** (Dine-in table or customer name/queue number) without forcing merchants to configure complex floor plans before taking their first order.

## 2. Readability, Money Formatting & Async States
- **Tabular Numbers for Currency & Totals**: Use `fontFeatures: [FontFeature.tabularFigures()]` on prices, line-item subtotals, taxes, totals, and cash-change displays so digits align cleanly during rapid quantity changes.
- **Explicit Async & Sync States**: Every async flow must handle **loading**, **empty**, and **error** states cleanly. Display offline/sync status subtly and calmly (offline mode is normal operation, never an alarming error banner that blocks the cashier).
- **Text Safety**: Guard menu titles, modifier lists, customer/table labels, and horizontal `Row` items inside fixed-width/narrow cards with `Expanded` / `Flexible`, `maxLines`, and `TextOverflow.ellipsis` (or use `Wrap` for multi-badge groups) so text and badges never overflow under font scaling.

## 3. Redneck UI Kit (`R` Prefix in `lib/shared/widgets/`) & Design Tokens
- **Brand Palette ("Espresso Charcoal & Burnt Terracotta")**:
  - Primary / Brand CTA: Burnt Terracotta (`#D94E28`)
  - Ink / Structural Dark: Espresso Charcoal (`#1C1917`)
  - Light Canvas & Card Surfaces: Warm Alabaster (`#FAF8F5`), Tonal Container (`#F2EFE9`)
  - Semantic F&B Status Accents: Paid/Synced Emerald (`#059669`), Open Bill/Pending Amber (`#D97706`), Dine-in Cobalt (`#2563EB`), Takeaway Teal (`#0D9488`), Void/Error Crimson (`#DC2626`)
- **Typography**: `Outfit` (`display*`, `headline*`, `title*`) for headings/categories and `Inter` (`body*`, `label*`) for menu items, forms, and `tabularFigures` currency amounts.
- **Consistent `R` Prefix**: Name general-purpose shared UI primitives with the `R` prefix (`RButton`, `RTextField`, `RPasswordField`, `RSelectField`, `RCard`, `RListTile`, `RBadge`, `RChip`, `RSegmentedControl`, `RSwitch`, `RRadio`, `RCheckbox`, `RQuantityStepper`, `RNumpad`, `RMoneyText`, `RStickyCartBar`, `RBottomSheet`, `RConfirmDialog`, `RToast`, `RSkeleton`, `REmptyState`) in `lib/shared/widgets/r_<name>.dart`. Prefer them over ad-hoc styled Material widgets inside feature pages.
- **Base Card Elevation over Borders**: Default base cards (`RCard`, `RCardVariant.elevated`) use `surfaceContainerLowest` (`#FFFFFF`) with an ultra-soft warm shadow and **no border** in Light mode (adapting via tonal surface lift in Dark mode). Reserve `tonal` (shadowless) for nested cards inside bottom sheets/modals and `outlined` for selected states.
- **Centralized Tokens**: Store spacing, border radii, surface roles, and semantic POS colors in `lib/core/theme/` (`AppColors`, `PosTokens`, `AppTheme`) instead of repeating magic numbers across screens.
- **Control Density & Height Parity**: Keep `RTextField` and `RButton` aligned across `small` (`40` dp), `medium` (`48` dp), and `large` (`56` dp) presets.
- **Icons**: Prefer `lucide_icons_flutter` (`LucideIcons.*`, e.g., `18` dp) consistently across forms, buttons, and POS cards, paired with clear labels where cashier speed benefits.
- **Slot-Based Composition & Zero Coupling**: Prefer `Widget` slots (`child`, `leading`, `trailing`, `footer`) and sensible Material 3 defaults with optional overrides. Shared widgets must remain **pure UI** — never import `features/` or Riverpod providers inside `lib/shared/widgets/`.
- **Widgetbook Preview**: Maintain preview stories in `widgetbook/stories/shared/` for every shared `R` component (`flutter run -t widgetbook/main.dart`).

## 4. Visual Craft & Anti-AI-Slop Standards
- **Purposeful POS Hierarchy**: Prioritize scannable menu items, high-contrast primary CTAs (e.g., Pay / Save Bill), and unmistakable separation between **Dine-in**, **Takeaway**, **Open Bill**, **Paid**, and **Void/Refund** states using semantic color tokens + badges (never color alone).
- **No Generic Template Slop**: Avoid monotonous identical stacked cards, plain lone white form cards on empty backgrounds, or raw default `OutlineInputBorder` + `CircularProgressIndicator` everywhere when tonal surface layering (`surface`, `surfaceContainerLow`, `surfaceContainer`), tactile F&B compositions (e.g., layered receipts/order previews), and purposeful motion (`PageController` parallax, staggered entrances, `AnimatedSwitcher`) fit better.
- **Theming**: Always read colors and typography from `Theme.of(context)` (`ColorScheme`, `TextTheme`) so Light/Dark modes and brand tokens stay consistent.

## 5. Rendering & Animation Performance (Zero-Jank 60/120fps)
- **Zero-Jank Keyboard & Form Layouts**: Never wrap form pages containing `TextField` / `RTextField` in `LayoutBuilder` + `IntrinsicHeight` + `Spacer()` inside a `SingleChildScrollView`—during soft-keyboard transitions, `viewInsets.bottom` changes every frame, triggering full `LayoutBuilder` rebuilds and expensive 2-pass `IntrinsicHeight` measurements. Instead, use `Column` → `Expanded(child: SingleChildScrollView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, ...))` with the primary CTA pinned below, or `CustomScrollView` + `Sliver*`.
- **Rebuild-Free Text Input Focus**: Never wrap `TextField` / `TextFormField` in `TweenAnimationBuilder` or call `setState` solely on focus changes. Rely on `InputDecoration`'s native `enabledBorder` / `focusedBorder` transitions and `WidgetStateColor.resolveWith(...)` for focus-aware icon or fill styling.
- **Lazy Catalog & Order Lists**: Always use `ListView.builder`, `GridView.builder`, or `CustomScrollView` with `SliverList` / `SliverGrid` for menu catalogs, open bills, and order histories. Never render dynamic collections via `Column(children: items.map(...).toList())` inside `SingleChildScrollView`, and avoid `shrinkWrap: true` nested scrollables.
- **Shadow, Opacity & Paint Isolation**: Wrap shadow-elevated cards (`RCard`) on form/scroll pages, complex charts, and continuous `AnimationController.repeat()` stages in `RepaintBoundary` so they do not re-rasterize during adjacent scroll or keyboard animations. Inside `AnimatedBuilder` (e.g., `PageView` parallax or ambient motion), pass static subtrees via the `child:` parameter so only lightweight `Transform` nodes execute per frame. Prefer `FadeTransition` / `AnimatedOpacity` over animating raw `Opacity` widgets in high-frequency loops (to avoid GPU `saveLayer`), and avoid `BackdropFilter` inside scrollable lists.
- **Curve Safety on `AnimatedContainer`**: Never pass overshoot curves (`Curves.easeOutBack`, `Curves.elasticOut`) to `AnimatedContainer` / `BoxDecoration` (overshooting `t > 1.0` causes negative `BoxShadow.blurRadius` or `Border.width` runtime assertions). Use `Curves.easeOutCubic` on `AnimatedContainer` and apply overshoot curves only on `AnimatedScale` / `ScaleTransition`.
