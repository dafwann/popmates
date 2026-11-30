import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:popmates/core/result/result.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/data/tmdb/tmdb_repository.dart';
import 'package:popmates/providers/search_provider.dart';
import 'package:popmates/ui/widgets/movie_search_picker.dart';
import 'package:provider/provider.dart';

class MockTmdbRepository extends Mock implements TmdbRepository {}

void main() {
  late MockTmdbRepository mockTmdb;
  late SearchProvider searchProvider;

  setUp(() {
    mockTmdb = MockTmdbRepository();
    searchProvider = SearchProvider(tmdbRepository: mockTmdb);
  });

  Widget createWidget({ValueChanged<Movie>? onSelect}) {
    return MaterialApp(
      home: ChangeNotifierProvider<SearchProvider>.value(
        value: searchProvider,
        child: MovieSearchPicker(onSelect: onSelect),
      ),
    );
  }

  testWidgets('MovieSearchPicker displays input, genre chips, and initial empty state', (tester) async {
    await tester.pumpWidget(createWidget());

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Find your next movie'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Sci-Fi'), findsOneWidget);
    expect(find.text('Animation'), findsOneWidget);
    expect(find.text('Comedy'), findsOneWidget);
  });

  testWidgets('MovieSearchPicker searches with debounce and triggers onSelect', (tester) async {
    const movie = Movie(
      id: 693134,
      title: 'Dune: Part Two',
      voteAverage: 8.7,
      releaseDate: '2024-02-27',
      genreIds: [878],
    );

    when(() => mockTmdb.searchMovies(query: 'dune', page: any(named: 'page')))
        .thenAnswer((_) async => const Ok([movie]));

    Movie? selected;
    await tester.pumpWidget(createWidget(onSelect: (m) => selected = m));

    // Enter search text
    await tester.enterText(find.byType(TextField), 'dune');
    // Fast-forward debounce timer (400ms)
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Verify search result appears
    expect(find.text('Dune: Part Two'), findsOneWidget);

    // Tap on the movie card
    await tester.tap(find.text('Dune: Part Two'));
    await tester.pumpAndSettle();

    expect(selected, isNotNull);
    expect(selected!.id, 693134);
  });

  testWidgets('Changing genre chip filters movies accordingly', (tester) async {
    const sciFiMovie = Movie(id: 1, title: 'SciFi Movie', voteAverage: 8.0, genreIds: [878]);
    const animMovie = Movie(id: 2, title: 'Animated Movie', voteAverage: 7.5, genreIds: [16]);

    when(() => mockTmdb.searchMovies(query: 'test', page: any(named: 'page')))
        .thenAnswer((_) async => const Ok([sciFiMovie, animMovie]));

    await tester.pumpWidget(createWidget());
    await tester.enterText(find.byType(TextField), 'test');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // All filter: both appear
    expect(find.text('SciFi Movie'), findsOneWidget);
    expect(find.text('Animated Movie'), findsOneWidget);

    // Tap Sci-Fi chip (scroll horizontally first if off-screen)
    await tester.ensureVisible(find.text('Sci-Fi'));
    await tester.tap(find.text('Sci-Fi'));
    await tester.pumpAndSettle();

    expect(find.text('SciFi Movie'), findsOneWidget);
    expect(find.text('Animated Movie'), findsNothing);
  });
}
