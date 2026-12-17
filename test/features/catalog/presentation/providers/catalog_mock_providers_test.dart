import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:redneck_pos/features/catalog/presentation/providers/catalog_mock_providers.dart';

void main() {
  group('CatalogMockNotifier category ordering', () {
    test(
      'reorders categories downward and upward with normalized sortOrder',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final notifier = container.read(catalogMockProvider.notifier);

        // Initial seeded order: Kopi(0), Non-Kopi(1), Makanan(2), Snack(3).
        // Move Kopi (0) to index 2 (after Makanan).
        notifier.reorderCategory(0, 2);
        var sorted = [...container.read(catalogMockProvider).categories]
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        expect(sorted.map((c) => c.id), [
          'cat-non-coffee',
          'cat-food',
          'cat-coffee',
          'cat-snack',
        ]);
        expect(sorted.map((c) => c.sortOrder), [0, 1, 2, 3]);

        // Move Snack (3) to top (0).
        notifier.reorderCategory(3, 0);
        sorted = [...container.read(catalogMockProvider).categories]
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        expect(sorted.map((c) => c.id), [
          'cat-snack',
          'cat-non-coffee',
          'cat-food',
          'cat-coffee',
        ]);
        expect(sorted.map((c) => c.sortOrder), [0, 1, 2, 3]);
      },
    );

    test('deleteCategory preserves sortOrder ordering when re-indexing', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(catalogMockProvider.notifier);

      // Create two empty categories appended at the end.
      final firstAdded = notifier.saveCategory(name: 'Dessert');
      final secondAdded = notifier.saveCategory(name: 'Promo');

      // Move Promo (index 5) before Dessert (index 4), then delete Dessert.
      notifier.reorderCategory(5, 4);
      final deleted = notifier.deleteCategory(firstAdded.id);
      expect(deleted, isTrue);

      final remaining = [...container.read(catalogMockProvider).categories]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      expect(remaining.last.id, secondAdded.id);
      expect(remaining.map((c) => c.sortOrder), [0, 1, 2, 3, 4]);
    });

    test('hides category reorder hint on reorder or manual dismiss', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(catalogMockProvider).showCategoryReorderHint,
        isTrue,
      );

      container.read(catalogMockProvider.notifier).dismissCategoryReorderHint();
      expect(
        container.read(catalogMockProvider).showCategoryReorderHint,
        isFalse,
      );

      final secondContainer = ProviderContainer();
      addTearDown(secondContainer.dispose);
      expect(
        secondContainer.read(catalogMockProvider).showCategoryReorderHint,
        isTrue,
      );
      secondContainer.read(catalogMockProvider.notifier).reorderCategory(0, 1);
      expect(
        secondContainer.read(catalogMockProvider).showCategoryReorderHint,
        isFalse,
      );
    });
  });

  group('CatalogMockNotifier bundle domain rules', () {
    test('resolves seeded bundle price, auto-disables when component is sold out, and guards component deletion', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(catalogMockProvider);
      final bundle = state.itemById('menu-7')!;

      expect(state.hasBundles, isTrue);
      expect(bundle.isBundle, isTrue);
      expect(bundle.basePrice, 29000);
      expect(state.normalPriceForBundle(bundle), 36000);
      expect(state.isEffectivelyAvailable(bundle), isTrue);
      expect(
        state.formatBundleSummary(bundle),
        'Paket • Kopi Susu Gula Aren + Croissant Butter',
      );

      // Delete guard protects both component item and locked variant.
      expect(state.bundlesUsingMenuItem('menu-1').map((b) => b.id), ['menu-7']);
      expect(state.bundlesUsingVariant('var-1a').map((b) => b.id), ['menu-7']);
      expect(
        container.read(catalogMockProvider.notifier).deleteMenuItem('menu-1'),
        isFalse,
      );

      // Marking Croissant Butter unavailable automatically disables bundle.
      container
          .read(catalogMockProvider.notifier)
          .toggleMenuAvailability('menu-6', false);
      final updated = container.read(catalogMockProvider);
      final updatedBundle = updated.itemById('menu-7')!;
      expect(updated.isEffectivelyAvailable(updatedBundle), isFalse);
      expect(updated.unavailabilityReason(updatedBundle), 'Croissant Butter');

      // Restoring component brings bundle back online.
      container
          .read(catalogMockProvider.notifier)
          .toggleMenuAvailability('menu-6', true);
      final restored = container.read(catalogMockProvider);
      expect(
        restored.isEffectivelyAvailable(restored.itemById('menu-7')!),
        isTrue,
      );
    });
  });
}
