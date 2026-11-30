import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/data/models/profile.dart';
import 'package:popmates/data/models/top4_item.dart';
import 'package:popmates/data/supabase/profile_repository.dart';
import 'package:popmates/data/supabase/review_repository.dart';
import 'package:popmates/data/supabase/top4_repository.dart';
import 'package:popmates/providers/profile_provider.dart';
import 'package:popmates/providers/top4_provider.dart';
import 'package:popmates/ui/screens/profile/profile_screen.dart';
import 'package:provider/provider.dart';

class MockProfileRepository extends Mock implements ProfileRepository {}

class MockReviewRepository extends Mock implements ReviewRepository {}

class MockTop4Repository extends Mock implements Top4Repository {}

void main() {
  group('Profile Model Tests', () {
    test('fromJson and toJson parse username, email, and id correctly', () {
      final json = {
        'id': 'u-alex-123',
        'username': 'alex',
        'email': 'alex@example.com',
        'created_at': '2026-11-29T10:00:00Z',
      };

      final profile = Profile.fromJson(json);
      expect(profile.id, 'u-alex-123');
      expect(profile.username, 'alex');
      expect(profile.email, 'alex@example.com');
      expect(profile.createdAt, isNotNull);

      final exported = profile.toJson();
      expect(exported['id'], 'u-alex-123');
      expect(exported['username'], 'alex');
      expect(exported['email'], 'alex@example.com');
    });
  });

  group('ProfileScreen Widget Tests (frames 14a-14g, FR-35, UC22)', () {
    late MockProfileRepository mockProfileRepo;
    late MockReviewRepository mockReviewRepo;
    late MockTop4Repository mockTop4Repo;

    final testProfile = Profile(
      id: 'u-alex',
      username: 'alex',
      email: 'alex@popmates.test',
      createdAt: DateTime.utc(2026, 11, 29),
    );

    setUp(() {
      mockProfileRepo = MockProfileRepository();
      mockReviewRepo = MockReviewRepository();
      mockTop4Repo = MockTop4Repository();

      when(() => mockProfileRepo.fetchCurrentProfile())
          .thenAnswer((_) async => testProfile);
      when(() => mockReviewRepo.fetchUserStats())
          .thenAnswer((_) async => (watched: 12, reviews: 8));
      when(() => mockTop4Repo.getTop4()).thenAnswer(
        (_) async => [
          const Top4Item(
            userId: 'u-alex',
            slot: 1,
            movieId: 101,
            movie: Movie(
              id: 101,
              title: 'Interstellar',
              posterPath: '/path1.jpg',
              voteAverage: 8.6,
            ),
          ),
        ],
      );
    });

    Widget createTestApp(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<ProfileProvider>(
            create: (_) => ProfileProvider(
              profileRepository: mockProfileRepo,
              reviewRepository: mockReviewRepo,
            ),
          ),
          ChangeNotifierProvider<Top4Provider>(
            create: (_) => Top4Provider(top4Repository: mockTop4Repo),
          ),
        ],
        child: MaterialApp(
          home: child,
        ),
      );
    }

    testWidgets('Renders user profile, stats, Account details and TMDB attribution (14a)',
        (tester) async {
      await tester.pumpWidget(createTestApp(const ProfileScreen()));
      await tester.pumpAndSettle();

      // Username & email header
      expect(find.text('alex'), findsNWidgets(2)); // Header & Account Details
      expect(find.text('alex@popmates.test'), findsNWidgets(2)); // Header & Account Details

      // Initial in avatar ('A')
      expect(find.text('A'), findsOneWidget);

      // Stats: 12 Watched, 8 Reviews
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Watched'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('Reviews'), findsOneWidget);

      // Top 4 header & Edit button
      expect(find.text('Top 4'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);

      // Account Details section
      expect(find.text('ACCOUNT DETAILS'), findsOneWidget);
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);

      // Action buttons (Reset password removed in SRS v2.1)
      expect(find.text('Reset password'), findsNothing);
      expect(find.text('Log out'), findsOneWidget);

      // TMDB Attribution note
      expect(
        find.text(
          'This product uses the TMDB API but is not endorsed or certified by TMDB.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Tapping Log out shows confirmation dialog (14d) and Stay dismisses it',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const ProfileScreen()));
      await tester.pumpAndSettle();

      // Find and tap "Log out" button
      final logoutButton = find.widgetWithText(InkWell, 'Log out');
      expect(logoutButton, findsOneWidget);
      await tester.ensureVisible(logoutButton);
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();

      // Dialog is displayed (frame 14d)
      expect(find.text('Log out?'), findsOneWidget);
      expect(
        find.text('You will sign out of alex.\nYour session will end and return to Login.'),
        findsOneWidget,
      );
      expect(find.text('Stay'), findsOneWidget);

      // Tap Stay
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();

      // Dialog dismissed
      expect(find.text('Log out?'), findsNothing);
      expect(find.text('alex'), findsWidgets);
    });
  });
}
