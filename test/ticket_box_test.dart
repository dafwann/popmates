import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:popmates/core/result/result.dart';
import 'package:popmates/data/models/ticket_card.dart';
import 'package:popmates/data/supabase/ticket_repository.dart';
import 'package:popmates/providers/ticket_provider.dart';
import 'package:popmates/ui/screens/ticket_box/ticket_box_screen.dart';
import 'package:provider/provider.dart';

class MockTicketRepository extends Mock implements TicketRepository {}

void main() {
  late MockTicketRepository mockRepo;
  late TicketProvider provider;

  final sampleTickets = [
    TicketCard(
      planId: 'p-1',
      userId: 'u-1',
      role: 'mate',
      status: 'pending',
      planType: 'group',
      startAt: DateTime.utc(2026, 12, 1, 19, 30),
      movieId: 101,
      movieTitle: 'Interstellar',
      hostId: 'h-alex',
      location: 'Cineplex Central',
      reviewed: false,
    ),
    TicketCard(
      planId: 'p-2',
      userId: 'u-1',
      role: 'mate',
      status: 'pending',
      planType: 'group',
      startAt: DateTime.utc(2026, 12, 5, 20, 0),
      movieId: 102,
      movieTitle: 'The Batman',
      hostId: 'h-tara',
      location: 'Studio XXI',
      reviewed: false,
    ),
    TicketCard(
      planId: 'p-3',
      userId: 'u-1',
      role: 'host',
      status: 'accepted',
      planType: 'group',
      startAt: DateTime.utc(2026, 11, 29, 14, 0),
      movieId: 103,
      movieTitle: 'Inside Out 2',
      hostId: 'u-1',
      location: 'Cinema XXI',
      reviewed: false,
    ),
    TicketCard(
      planId: 'p-4',
      userId: 'u-1',
      role: 'mate',
      status: 'declined',
      planType: 'group',
      startAt: DateTime.utc(2026, 11, 20, 18, 0),
      movieId: 104,
      movieTitle: 'Dune: Part Two',
      hostId: 'h-bob',
      reviewed: false,
    ),
    TicketCard(
      planId: 'p-5',
      userId: 'u-1',
      role: 'mate',
      status: 'canceled',
      planType: 'group',
      startAt: DateTime.utc(2026, 11, 12, 19, 0),
      movieId: 105,
      movieTitle: 'Everything Everywhere',
      hostId: 'h-alex',
      reviewed: false,
    ),
    TicketCard(
      planId: 'p-6',
      userId: 'u-1',
      role: 'host',
      status: 'finished',
      planType: 'personal',
      startAt: DateTime.utc(2026, 10, 15, 20, 0),
      movieId: 106,
      movieTitle: 'Oppenheimer',
      hostId: 'u-1',
      reviewed: true,
    ),
  ];

  setUp(() {
    mockRepo = MockTicketRepository();
    when(() => mockRepo.fetchTicketCards()).thenAnswer((_) async => sampleTickets);
    when(() => mockRepo.respondInvite(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    provider = TicketProvider(ticketRepository: mockRepo);
  });

  Widget buildTestWidget() {
    return MaterialApp(
      home: ChangeNotifierProvider<TicketProvider>.value(
        value: provider,
        child: const TicketBoxScreen(),
      ),
    );
  }

  group('TicketProvider Unit Tests (Fase 6B)', () {
    test('Calculates pendingCount correctly', () async {
      await provider.refresh();
      expect(provider.pendingCount, equals(2));
    });

    test('respondInvite calls repository and refreshes', () async {
      when(() => mockRepo.respondInvite('p-1', true))
          .thenAnswer((_) async => const Ok(null));
      await provider.refresh();

      final res = await provider.respondInvite('p-1', true);
      expect(res.isOk, isTrue);
      verify(() => mockRepo.respondInvite('p-1', true)).called(1);
    });
  });

  group('TicketBoxScreen Widget Tests (frames 09a..09l)', () {
    testWidgets('Renders Ticket Box header, all tab chips, and badge count',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Ticket Box'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Pending'), findsWidgets);
      expect(find.text('Accepted'), findsWidgets);
      expect(find.text('Declined'), findsWidgets);
      expect(find.text('Canceled'), findsWidgets);
      expect(find.text('Finished'), findsWidgets);

      // Pending badge shows '2'
      expect(find.text('2'), findsOneWidget);

      // Default All tab shows cards
      expect(find.text('Interstellar'), findsOneWidget);
      expect(find.text('The Batman'), findsOneWidget);
      expect(find.text('Inside Out 2'), findsOneWidget);
    });

    testWidgets('Switching to Pending tab displays only Pending cards with Accept & Decline',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap 'Pending' tab chip (the first one is the tab chip)
      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();

      expect(find.text('Interstellar'), findsOneWidget);
      expect(find.text('The Batman'), findsOneWidget);
      expect(find.text('Inside Out 2'), findsNothing);

      // Action buttons appear for pending
      expect(find.text('Accept'), findsNWidgets(2));
      expect(find.text('Decline'), findsNWidgets(2));
    });

    testWidgets('Switching to Finished tab displays Finished card with no buttons',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Finished').first);
      await tester.pumpAndSettle();

      expect(find.text('Oppenheimer'), findsOneWidget);
      expect(find.text('Accept'), findsNothing);
      expect(find.text('Cancel'), findsNothing);
    });

    testWidgets('Empty tab displays friendly empty state (09g)', (tester) async {
      // Re-mock with no tickets
      when(() => mockRepo.fetchTicketCards()).thenAnswer((_) async => []);
      await provider.refresh();

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('No All tickets yet'), findsOneWidget);
    });

    testWidgets('Accepting an invitation triggers RPC and shows success snackbar',
        (tester) async {
      when(() => mockRepo.respondInvite('p-2', true))
          .thenAnswer((_) async => const Ok(null));

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap Pending tab chip
      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();

      // Tap the first Accept button
      await tester.tap(find.text('Accept').first);
      await tester.pumpAndSettle();

      expect(find.text('Invitation accepted!'), findsOneWidget);
    });

    testWidgets('Accepting expired invite displays error toast (09k)',
        (tester) async {
      when(() => mockRepo.respondInvite(any(), true)).thenAnswer((_) async =>
          const Err('Jam tayang sudah lewat, tidak bisa Accept'));

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept').first);
      await tester.pumpAndSettle();

      expect(find.text('Jam tayang sudah lewat, tidak bisa Accept'), findsOneWidget);
    });
  });
}
