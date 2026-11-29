import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/providers/top4_provider.dart';

void main() {
  group('Top4Provider Logic Tests (FR-15)', () {
    late Top4Provider provider;

    final movieA = const Movie(
      id: 101,
      title: 'Movie Alpha',
      voteAverage: 8.5,
      releaseDate: '2024-01-01',
    );

    final movieB = const Movie(
      id: 102,
      title: 'Movie Beta',
      voteAverage: 7.9,
      releaseDate: '2023-05-10',
    );

    final movieC = const Movie(
      id: 103,
      title: 'Movie Gamma',
      voteAverage: 9.0,
      releaseDate: '2022-11-20',
    );

    setUp(() {
      provider = Top4Provider();
      provider.enterEditMode();
    });

    test('Initial edit slots are all empty (null)', () {
      expect(provider.editSlots.length, 4);
      expect(provider.isEditEmpty, isTrue);
      expect(provider.editSlots.every((m) => m == null), isTrue);
    });

    test('Can assign movie to empty slot in edit mode', () {
      final success = provider.setSlot(0, movieA);
      expect(success, isTrue);
      expect(provider.editSlots[0]?.id, 101);
      expect(provider.editSlots[0]?.title, 'Movie Alpha');
    });

    test('Duplicate prevention: Cannot place the same movie into 2 slots (06o)', () {
      // 1. Assign movieA to Slot 1 (index 0)
      final ok1 = provider.setSlot(0, movieA);
      expect(ok1, isTrue);
      expect(provider.isMovieInTop4(movieA.id), isTrue);

      // 2. Attempt to assign movieA to Slot 2 (index 1) -> must fail
      final ok2 = provider.setSlot(1, movieA);
      expect(ok2, isFalse, reason: 'Duplicate movie in two slots must be forbidden');
      expect(provider.editSlots[1], isNull);

      // 3. Assigning a different movie (movieB) to Slot 2 should succeed
      final ok3 = provider.setSlot(1, movieB);
      expect(ok3, isTrue);
      expect(provider.editSlots[1]?.id, 102);
    });

    test('Can clear a slot (tap x action)', () {
      provider.setSlot(0, movieA);
      expect(provider.editSlots[0], isNotNull);

      provider.clearSlot(0);
      expect(provider.editSlots[0], isNull);
    });

    test('Reordering slots moves items properly', () {
      provider.setSlot(0, movieA);
      provider.setSlot(1, movieB);
      provider.setSlot(2, movieC);

      expect(provider.editSlots[0]?.id, 101);
      expect(provider.editSlots[1]?.id, 102);
      expect(provider.editSlots[2]?.id, 103);

      // Move slot 0 (Alpha) to slot 2 (between Beta and Gamma or after Beta)
      // reorderSlots(0, 2): in list view drag, oldIndex=0, newIndex=2 -> index 1
      provider.reorderSlots(0, 2);

      // Result: Slot 0 was movieB, Slot 1 is movieA, Slot 2 is movieC
      expect(provider.editSlots[0]?.id, 102);
      expect(provider.editSlots[1]?.id, 101);
      expect(provider.editSlots[2]?.id, 103);
    });

    test('Cancel edit mode discards unstaged changes', () {
      provider.setInitialSlots([movieA, null, null, null]);
      expect(provider.slots[0]?.id, 101);

      provider.enterEditMode();
      provider.setSlot(1, movieB);
      expect(provider.editSlots[1]?.id, 102);

      provider.cancelEditMode();
      expect(provider.isEditMode, isFalse);
      expect(provider.slots[1], isNull);
    });
  });
}
