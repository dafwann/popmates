import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:popmates/core/result/result.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/data/models/profile.dart';
import 'package:popmates/data/supabase/plan_repository.dart';
import 'package:popmates/providers/create_plan_provider.dart';
import 'package:popmates/ui/screens/create_plan/create_plan_screen.dart';

class MockPlanRepository extends Mock implements PlanRepository {}

class FakeMovie extends Fake implements Movie {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeMovie());
    registerFallbackValue(DateTime.now());
  });

  late MockPlanRepository mockPlanRepo;
  late CreatePlanProvider provider;

  const testMovie = Movie(
    id: 101,
    title: 'Interstellar',
    posterPath: '/interstellar.jpg',
    releaseDate: '2014-11-07',
    voteAverage: 8.7,
  );

  const mateAlex = Profile(id: 'mate-alex-456', username: 'alex');

  setUp(() {
    mockPlanRepo = MockPlanRepository();
    provider = CreatePlanProvider(
      planRepository: mockPlanRepo,
      currentUserId: 'self-1',
      currentUsername: 'daffa',
    );
  });

  Widget createSubject({Movie? initialMovie}) {
    return MaterialApp(
      home: ChangeNotifierProvider<CreatePlanProvider>.value(
        value: provider,
        child: CreatePlanScreen(initialMovie: initialMovie),
      ),
    );
  }

  group('CreatePlanScreen Widget Tests (frames 08a..08q)', () {
    testWidgets('Renders all labels and disabled Save plan button on start (08a)', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      expect(find.text('NEW PLAN'), findsOneWidget);
      expect(find.text('Plan Movie Time'), findsOneWidget);
      expect(find.text('MOVIE'), findsOneWidget);
      expect(find.text('Choose a movie'), findsOneWidget);
      expect(find.text('TYPE'), findsOneWidget);
      expect(find.text('Group'), findsOneWidget);
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('DATE'), findsOneWidget);
      expect(find.text('TIME'), findsOneWidget);
      expect(find.text('LOCATION'), findsOneWidget);
      expect(find.text('TAG MATES (USERNAME)'), findsOneWidget);
      expect(find.text('NOTE (OPTIONAL)'), findsOneWidget);
      expect(find.text('Save plan'), findsOneWidget);
      expect(find.text('Mates get a Pop Pass in their Ticket Box'), findsOneWidget);

      // Save plan button is disabled
      final elevatedButton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(elevatedButton.onPressed, isNull);
    });

    testWidgets('Switching to Personal hides TAG MATES and updates footer text (08g)', (tester) async {
      await tester.pumpWidget(createSubject());
      await tester.pumpAndSettle();

      expect(find.text('TAG MATES (USERNAME)'), findsOneWidget);

      // Tap 'Personal'
      await tester.tap(find.text('Personal'));
      await tester.pumpAndSettle();

      expect(find.text('TAG MATES (USERNAME)'), findsNothing);
      expect(find.text('Personal plans are automatically accepted'), findsOneWidget);
    });

    testWidgets('Group with movie, date, and time but no mate keeps Save plan disabled (08h)', (tester) async {
      await tester.pumpWidget(createSubject(initialMovie: testMovie));
      await tester.pumpAndSettle();

      // Movie is prefilled
      expect(find.text('Interstellar'), findsOneWidget);

      // Set date and time
      provider.setDate(DateTime.now().add(const Duration(days: 2)));
      provider.setTime(const TimeOfDay(hour: 19, minute: 30));
      await tester.pumpAndSettle();

      // Tag mates is empty -> button still disabled
      final elevatedButton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(elevatedButton.onPressed, isNull);
    });

    testWidgets('Adding mate via search result enables Save plan button (08j -> 08k)', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      when(() => mockPlanRepo.findProfile('alex')).thenAnswer((_) async => mateAlex);

      await tester.pumpWidget(createSubject(initialMovie: testMovie));
      await tester.pumpAndSettle();

      provider.setDate(DateTime.now().add(const Duration(days: 2)));
      provider.setTime(const TimeOfDay(hour: 19, minute: 30));
      await tester.pumpAndSettle();

      // Enter username 'alex'
      final usernameField = find.widgetWithText(TextField, 'Type exact username');
      await tester.enterText(usernameField, 'alex');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      // Search result tile appears (08j)
      expect(find.text('Tap to add'), findsOneWidget);

      // Tap 'Tap to add'
      await tester.tap(find.text('Tap to add'));
      await tester.pumpAndSettle();

      // Mate chip is displayed (08k)
      expect(find.text('alex'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsWidgets); // Header close and mate chip close

      // Save plan button is now enabled
      final elevatedButton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(elevatedButton.onPressed, isNotNull);
    });

    testWidgets('Failed save plan shows error message without wiping form data (08q)', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      when(() => mockPlanRepo.createPlan(
            movie: any(named: 'movie'),
            type: any(named: 'type'),
            startAt: any(named: 'startAt'),
            location: any(named: 'location'),
            note: any(named: 'note'),
            mates: any(named: 'mates'),
          )).thenAnswer((_) async => const Err('Gagal menyimpan plan. Coba lagi.'));

      await tester.pumpWidget(createSubject(initialMovie: testMovie));
      await tester.pumpAndSettle();

      // Switch to personal for quick test
      await tester.tap(find.text('Personal'));
      provider.setDate(DateTime.now().add(const Duration(days: 2)));
      provider.setTime(const TimeOfDay(hour: 19, minute: 30));
      await tester.pumpAndSettle();

      // Tap Save plan
      await tester.tap(find.text('Save plan'));
      await tester.pumpAndSettle();

      // Error message is shown
      expect(find.text('Gagal menyimpan plan. Coba lagi.'), findsOneWidget);

      // Form data preserved
      expect(find.text('Interstellar'), findsOneWidget);
    });
  });
}
