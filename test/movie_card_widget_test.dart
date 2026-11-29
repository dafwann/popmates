import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/ui/widgets/movie_card.dart';

void main() {
  const testMovie = Movie(
    id: 693134,
    title: 'Dune: Part Two',
    releaseDate: '2024-02-27',
    voteAverage: 8.7,
    genreIds: [878, 12],
  );

  testWidgets('MovieCard poster variant displays title, year, rating, and NO genre', (tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MovieCard(
            movie: testMovie,
            variant: MovieCardVariant.poster,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    // Verify Title
    expect(find.text('Dune: Part Two'), findsOneWidget);
    // Verify Year
    expect(find.text('2024'), findsOneWidget);
    // Verify Rating number
    expect(find.text('8.7'), findsOneWidget);

    // CRITICAL DESIGN RULE: NO GENRE TEXT ON CARDS
    expect(find.text('Sci-Fi'), findsNothing);
    expect(find.text('Adventure'), findsNothing);

    // Verify onTap
    await tester.tap(find.byType(MovieCard));
    expect(tapped, isTrue);
  });

  testWidgets('MovieCard displays 0.0 rating correctly for unrated movie', (tester) async {
    const unratedMovie = Movie(
      id: 999,
      title: 'Upcoming',
      voteAverage: 0.0,
      releaseDate: '2027-01-01',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MovieCard(
            movie: unratedMovie,
            variant: MovieCardVariant.listRow,
          ),
        ),
      ),
    );

    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('2027'), findsOneWidget);
    expect(find.text('0.0'), findsOneWidget);
  });
}
