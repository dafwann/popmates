import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:popmates/core/review_rules.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/data/models/pop_pass_data.dart';
import 'package:popmates/data/models/review.dart';
import 'package:popmates/data/supabase/review_repository.dart';
import 'package:popmates/providers/review_provider.dart';
import 'package:popmates/ui/screens/mates_review/mates_review_screen.dart';
import 'package:popmates/ui/screens/write_review/write_review_screen.dart';
import 'package:popmates/ui/widgets/pill_button.dart';
import 'package:provider/provider.dart';

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  group('Review Rules Pure Functions (FR-30, FR-31, FR-32)', () {
    test('calculateMatesAverage handles empty list', () {
      expect(calculateMatesAverage([]), 0.0);
    });

    test('calculateMatesAverage handles single rating', () {
      expect(calculateMatesAverage([8]), 8.0);
      expect(calculateMatesAverage([10]), 10.0);
    });

    test('calculateMatesAverage calculates average rounded to 1 decimal place', () {
      // 25 / 3 = 8.333333333333334 -> 8.3
      expect(calculateMatesAverage([8, 9, 8]), 8.3);
      // 22 / 3 = 7.333333333333333 -> 7.3
      expect(calculateMatesAverage([7, 7, 8]), 7.3);
      // 27 / 3 = 9.0 -> 9.0
      expect(calculateMatesAverage([10, 9, 8]), 9.0);
      // 26 / 3 = 8.666666666666666 -> 8.7
      expect(calculateMatesAverage([9, 9, 8]), 8.7);
    });

    test('formatAverageScore formats correctly', () {
      expect(formatAverageScore(8.3), '8.3');
      expect(formatAverageScore(9.0), '9.0');
      expect(formatAverageScore(0.0), '0.0');
    });

    test('calculateWatchedCount and calculatePlanReviewsCount', () {
      expect(calculateWatchedCount(['finished', 'accepted', 'finished', 'declined']), 2);
      expect(calculatePlanReviewsCount(['plan-1', null, 'plan-2', '', 'plan-3']), 3);
    });
  });

  group('Review Model Tests', () {
    test('fromJson parses author username from joined profiles or direct map', () {
      final json = {
        'id': 'rev-1',
        'movie_id': 101,
        'author_id': 'u-alex',
        'plan_id': 'p-1',
        'rating': 9,
        'body': 'Mind-blowing movie!',
        'created_at': '2026-11-29T12:00:00Z',
        'profiles': {'username': 'alex'},
      };

      final review = Review.fromJson(json);
      expect(review.id, 'rev-1');
      expect(review.movieId, 101);
      expect(review.authorId, 'u-alex');
      expect(review.authorUsername, 'alex');
      expect(review.planId, 'p-1');
      expect(review.rating, 9);
      expect(review.body, 'Mind-blowing movie!');
      expect(review.body?.isNotEmpty, true);
    });

    test('toInsertJson excludes nulls and id', () {
      final review = Review(
        id: 'temp',
        movieId: 101,
        authorId: 'u-1',
        rating: 8,
        body: 'Great',
        planId: null,
        createdAt: DateTime.utc(2026, 11, 29, 12, 0),
      );

      final insertJson = review.toInsertJson();
      expect(insertJson['movie_id'], 101);
      expect(insertJson['author_id'], 'u-1');
      expect(insertJson['rating'], 8);
      expect(insertJson['body'], 'Great');
      expect(insertJson.containsKey('id'), false);
      expect(insertJson.containsKey('plan_id'), false);
    });
  });

  group('WriteReviewScreen Widget Tests (frames 11a-11g)', () {
    late MockReviewRepository mockRepo;
    const testMovie = Movie(
      id: 101,
      title: 'Interstellar',
      releaseDate: '2014-11-07',
      voteAverage: 8.6,
    );

    setUp(() {
      mockRepo = MockReviewRepository();
    });

    Widget createTestApp(Widget child) {
      return MaterialApp(
        home: ChangeNotifierProvider<ReviewProvider>(
          create: (_) => ReviewProvider(reviewRepository: mockRepo),
          child: child,
        ),
      );
    }

    testWidgets('Renders 10 stars and disables Post button initially (11a)', (tester) async {
      await tester.pumpWidget(createTestApp(
        const WriteReviewScreen(
          movie: testMovie,
          planId: 'p-1',
          planType: 'group',
          subtitle: 'Sun, Nov 29 · Cineplex Central',
        ),
      ));

      // Title & subtitle
      expect(find.text('Interstellar'), findsOneWidget);
      expect(find.text('Sun, Nov 29 · Cineplex Central'), findsOneWidget);

      // Star prompt
      expect(find.text('Tap bintang untuk menilai (1–10)'), findsOneWidget);

      // 10 outline star icons
      expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(10));

      // Post review button exists and has onPressed == null
      final pillButtonFinder = find.widgetWithText(PillButton, 'Post review');
      expect(pillButtonFinder, findsOneWidget);
      final pillButton = tester.widget<PillButton>(pillButtonFinder);
      expect(pillButton.onPressed, isNull);

      // Irreversible note is displayed
      expect(
        find.text('Review tidak dapat diedit atau dihapus setelah diposting'),
        findsOneWidget,
      );
    });

    testWidgets('Tapping star updates score and enables Post review button (11b)', (tester) async {
      await tester.pumpWidget(createTestApp(
        const WriteReviewScreen(
          movie: testMovie,
          planId: 'p-1',
          planType: 'group',
        ),
      ));

      // Find star icons (initially unfilled)
      final stars = find.byIcon(Icons.star_outline_rounded);
      expect(stars, findsNWidgets(10));

      // Tap 8th star (index 7)
      await tester.tap(stars.at(7));
      await tester.pumpAndSettle();

      // Displays score "8 / 10"
      expect(find.text('8 / 10'), findsOneWidget);

      // Button is now enabled
      final pillButtonFinder = find.widgetWithText(PillButton, 'Post review');
      final pillButton = tester.widget<PillButton>(pillButtonFinder);
      expect(pillButton.onPressed, isNotNull);
    });

    testWidgets('Typing thoughts updates character counter up to 500', (tester) async {
      await tester.pumpWidget(createTestApp(
        const WriteReviewScreen(
          movie: testMovie,
          planId: 'p-1',
          planType: 'personal',
        ),
      ));

      // Counter initially 0/500
      expect(find.text('0/500'), findsOneWidget);

      // Enter review thoughts
      await tester.enterText(find.byType(TextField), 'Masterpiece');
      await tester.pump();

      // Counter updates to 11/500
      expect(find.text('11/500'), findsOneWidget);
    });

    testWidgets('10 stars do not overflow on narrow screens (360dp & 320dp)', (tester) async {
      for (final width in [360.0, 320.0]) {
        tester.view.physicalSize = Size(width, 800.0);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(createTestApp(
          const WriteReviewScreen(
            movie: testMovie,
            planId: null,
            planType: null,
          ),
        ));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(10));
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('MatesReviewScreen Widget Tests (frames 12a-12g)', () {
    late MockReviewRepository mockRepo;
    const testMovie = Movie(
      id: 101,
      title: 'Interstellar',
      releaseDate: '2014-11-07',
      voteAverage: 8.6,
    );

    setUp(() {
      mockRepo = MockReviewRepository();
    });

    Widget createTestApp(Widget child) {
      return MaterialApp(
        home: ChangeNotifierProvider<ReviewProvider>(
          create: (_) => ReviewProvider(reviewRepository: mockRepo),
          child: child,
        ),
      );
    }

    testWidgets('Displays movie header, dynamic average card, and reviews (12a, 12b)', (tester) async {
      final reviews = [
        Review(
          id: 'r-1',
          movieId: 101,
          authorId: 'u-alex',
          authorUsername: 'alex',
          rating: 9,
          body: 'Mind-blowing visuals and score.',
          createdAt: DateTime.utc(2026, 11, 29, 21, 30),
        ),
        Review(
          id: 'r-2',
          movieId: 101,
          authorId: 'u-jamie',
          authorUsername: 'jamie',
          rating: 8,
          body: 'A bit long but unforgettable.',
          createdAt: DateTime.utc(2026, 11, 29, 21, 45),
        ),
      ];

      when(() => mockRepo.fetchReviewsForPlan('plan-123'))
          .thenAnswer((_) async => reviews);
      when(() => mockRepo.fetchPlanMates('plan-123'))
          .thenAnswer((_) async => [
                const PlanMate(userId: 'u-alex', username: 'alex', role: 'host', status: 'accepted'),
                const PlanMate(userId: 'u-jamie', username: 'jamie', role: 'mate', status: 'accepted'),
              ]);

      await tester.pumpWidget(createTestApp(
        const MatesReviewScreen(
          movie: testMovie,
          planId: 'plan-123',
          isGroup: true,
          subtitle: 'Sun, Nov 29 · Cineplex Central',
        ),
      ));

      await tester.pumpAndSettle();

      // Movie title and location
      expect(find.text('Interstellar'), findsOneWidget);
      expect(find.text('Sun, Nov 29 · Cineplex Central'), findsOneWidget);

      // Average from 2 mates (9 + 8) / 2 = 8.5
      expect(find.text('Average from 2 mates'), findsOneWidget);
      expect(find.text('8.5'), findsOneWidget);

      // Review cards for alex and jamie
      expect(find.text('alex'), findsOneWidget);
      expect(find.text('Mind-blowing visuals and score.'), findsOneWidget);
      expect(find.text('jamie'), findsOneWidget);
      expect(find.text('A bit long but unforgettable.'), findsOneWidget);
    });

    testWidgets('Renders placeholder card for unreviewed mate (12c)', (tester) async {
      final reviews = [
        Review(
          id: 'r-1',
          movieId: 101,
          authorId: 'u-alex',
          authorUsername: 'alex',
          rating: 9,
          body: 'Great movie',
          createdAt: DateTime.utc(2026, 11, 29, 21, 30),
        ),
      ];

      when(() => mockRepo.fetchReviewsForPlan('plan-123'))
          .thenAnswer((_) async => reviews);
      when(() => mockRepo.fetchPlanMates('plan-123'))
          .thenAnswer((_) async => [
                const PlanMate(userId: 'u-alex', username: 'alex', role: 'host', status: 'accepted'),
                const PlanMate(userId: 'u-tara', username: 'tara', role: 'mate', status: 'accepted'),
              ]);

      await tester.pumpWidget(createTestApp(
        const MatesReviewScreen(
          movie: testMovie,
          planId: 'plan-123',
          isGroup: true,
        ),
      ));

      await tester.pumpAndSettle();

      // Tara hasn't reviewed yet -> 12c placeholder
      expect(find.text('tara'), findsOneWidget);
      expect(find.text('Belum menulis review'), findsOneWidget);
    });
  });
}
