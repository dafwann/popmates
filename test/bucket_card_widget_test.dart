import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/models/bucket_item.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/ui/widgets/bucket_card.dart';

void main() {
  group('BucketCard Widget Tests (FR-14 / 06a)', () {
    final testMovie = const Movie(
      id: 693134,
      title: 'Dune: Part Two',
      releaseDate: '2024-03-01',
      voteAverage: 8.7,
      posterPath: '/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg',
    );

    final testItem = BucketItem(
      userId: 'test-user-uuid',
      movieId: testMovie.id,
      addedAt: DateTime(2024, 3, 2, 10, 0),
      movie: testMovie,
    );

    testWidgets('Renders movie title, year, rating and Plan button', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BucketCard(
              item: testItem,
            ),
          ),
        ),
      );

      // Verify title
      expect(find.text('Dune: Part Two'), findsOneWidget);

      // Verify release year
      expect(find.text('2024'), findsOneWidget);

      // Verify rating
      expect(find.text('8.7'), findsOneWidget);

      // Verify Plan button
      expect(find.text('Plan'), findsOneWidget);
    });

    testWidgets('Tapping Plan button triggers onPlanPressed callback', (tester) async {
      bool planTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BucketCard(
              item: testItem,
              onPlanPressed: () {
                planTapped = true;
              },
            ),
          ),
        ),
      );

      final planButton = find.widgetWithText(ElevatedButton, 'Plan');
      expect(planButton, findsOneWidget);

      await tester.tap(planButton);
      await tester.pumpAndSettle();

      expect(planTapped, isTrue);
    });
  });
}
