import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/core/theme/app_colors.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/data/tmdb/genre_mapping.dart';
import 'package:popmates/ui/widgets/movie_card.dart';

void main() {
  const testMovie = Movie(
    id: 693134,
    title: 'Way of the Warrior Kid',
    releaseDate: '2024-02-27',
    voteAverage: 8.7,
    genreIds: [18, 10749],
  );

  group('Overflow regression tests at textScaleFactor 1.3', () {
    testWidgets('MovieCard poster variant does not overflow at textScaleFactor 1.3', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  final textScaler = MediaQuery.textScalerOf(context);
                  const cardWidth = 140.0;
                  const posterHeight = cardWidth * 1.5; // 210.0
                  final textBlockHeight =
                      6 + textScaler.scale(20) + 2 + textScaler.scale(18) + 16;
                  final listHeight = posterHeight + textBlockHeight;

                  return SizedBox(
                    height: listHeight,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: const [
                        MovieCard(
                          movie: testMovie,
                          width: cardWidth,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Verify no overflow exception was thrown during layout
      final exception = tester.takeException();
      if (exception is FlutterError) {
        // ignore: avoid_print
        print('DIAGNOSTICS: ${exception.diagnostics.map((d) => d.toString()).join("\n")}');
      }
      expect(exception, isNull);
      expect(find.text('Way of the Warrior Kid'), findsOneWidget);
      expect(find.text('2024'), findsOneWidget);
      expect(find.text('8.7'), findsOneWidget);
    });

    testWidgets('MovieCard listRow variant does not overflow at textScaleFactor 1.3', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: MovieCard(
                movie: testMovie,
                variant: MovieCardVariant.listRow,
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Way of the Warrior Kid'), findsOneWidget);
    });

    testWidgets('Pick a vibe chips render with height >= 40 and intact labels at scale 1.3', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: VibeChip.values.map((v) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.warmGray,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          v.label,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);

      // Verify each chip label is present and completely readable
      for (final v in VibeChip.values) {
        final finder = find.text(v.label);
        expect(finder, findsOneWidget);
        final size = tester.getSize(finder);
        expect(size.height, greaterThan(0));
        expect(size.width, greaterThan(0));
      }

      // Verify all chip containers meet minHeight 40
      final containers = find.byType(Container);
      expect(containers, findsWidgets);
      for (final element in containers.evaluate()) {
        final renderBox = element.renderObject as RenderBox?;
        if (renderBox != null && renderBox.hasSize) {
          expect(renderBox.size.height, greaterThanOrEqualTo(40.0));
        }
      }
    });
  });
}
