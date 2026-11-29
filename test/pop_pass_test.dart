import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:popmates/core/result/result.dart';
import 'package:popmates/core/ticket_rules.dart';
import 'package:popmates/data/models/pop_pass_data.dart';
import 'package:popmates/data/supabase/ticket_repository.dart';
import 'package:popmates/providers/ticket_provider.dart';
import 'package:popmates/ui/screens/pop_pass/pop_pass_screen.dart';
import 'package:provider/provider.dart';

class MockTicketRepository extends Mock implements TicketRepository {}

void main() {
  group('Ticket Code Generation (FR-29, UC18)', () {
    test('formats POP-XXXX-HOST with uppercase and 4 hex chars', () {
      expect(generateTicketCode('0421-abcd-efgh', 'alex'), 'POP-0421-ALEX');
      expect(generateTicketCode('1a2b-3c4d', 'jamie'), 'POP-1A2B-JAMIE');
      expect(generateTicketCode('f0e1', 'tara'), 'POP-F0E1-TARA');
    });

    test('handles hyphens and short plan IDs gracefully', () {
      expect(generateTicketCode('-a1b2-', 'host'), 'POP-A1B2-HOST');
      expect(generateTicketCode('ab', 'user'), 'POP-AB00-USER');
      expect(generateTicketCode('', 'host'), 'POP-0000-HOST');
    });
  });

  group('PopPassData Model', () {
    test('computes ticketCode and status properties correctly', () {
      final data = PopPassData(
        planId: '0421-plan-id',
        movieId: 101,
        movieTitle: 'Interstellar',
        posterPath: '/path.jpg',
        startAt: DateTime.utc(2026, 11, 29, 19, 30),
        location: 'Cineplex Central',
        planType: 'group',
        hostId: 'h-alex',
        hostUsername: 'alex',
        myStatus: 'pending',
        myRole: 'mate',
        mates: [
          const PlanMate(
            userId: 'h-alex',
            username: 'alex',
            role: 'host',
            status: 'accepted',
          ),
          const PlanMate(
            userId: 'u-me',
            username: 'You',
            role: 'mate',
            status: 'pending',
            isMe: true,
          ),
        ],
      );

      expect(data.ticketCode, 'POP-0421-ALEX');
      expect(data.posterUrl(), 'https://image.tmdb.org/t/p/w500/path.jpg');
      expect(data.isGroup, true);
      expect(data.isPersonal, false);
      expect(data.isPending, true);
      expect(data.isAccepted, false);
      expect(data.isFinal, false);
    });

    test('isFinal returns true for finished, declined, canceled', () {
      PopPassData makeWithStatus(String status) => PopPassData(
            planId: 'p1',
            movieId: 1,
            movieTitle: 'Movie',
            startAt: DateTime.utc(2026, 1, 1),
            planType: 'personal',
            hostId: 'u1',
            hostUsername: 'me',
            myStatus: status,
            myRole: 'host',
          );

      expect(makeWithStatus('finished').isFinal, true);
      expect(makeWithStatus('declined').isFinal, true);
      expect(makeWithStatus('canceled').isFinal, true);
      expect(makeWithStatus('accepted').isFinal, false);
      expect(makeWithStatus('pending').isFinal, false);
    });
  });

  group('PopPassScreen Widget Tests', () {
    late MockTicketRepository mockRepo;
    late TicketProvider provider;

    final pendingGroupData = PopPassData(
      planId: '0421-abcd-ef01',
      movieId: 101,
      movieTitle: 'Interstellar',
      startAt: DateTime.utc(2026, 11, 29, 19, 30),
      location: 'Cineplex Central',
      planType: 'group',
      hostId: 'h-alex',
      hostUsername: 'alex',
      myStatus: 'pending',
      myRole: 'mate',
      mates: [
        const PlanMate(
          userId: 'h-alex',
          username: 'alex',
          role: 'host',
          status: 'accepted',
        ),
        const PlanMate(
          userId: 'u-me',
          username: 'You',
          role: 'mate',
          status: 'pending',
          isMe: true,
        ),
        const PlanMate(
          userId: 'u-jamie',
          username: 'jamie',
          role: 'mate',
          status: 'accepted',
        ),
      ],
    );

    final acceptedGroupData = PopPassData(
      planId: '0421-abcd-ef01',
      movieId: 101,
      movieTitle: 'Interstellar',
      startAt: DateTime.utc(2026, 11, 29, 19, 30),
      location: 'Cineplex Central',
      planType: 'group',
      hostId: 'h-alex',
      hostUsername: 'alex',
      myStatus: 'accepted',
      myRole: 'mate',
      mates: [
        const PlanMate(
          userId: 'h-alex',
          username: 'alex',
          role: 'host',
          status: 'accepted',
        ),
        const PlanMate(
          userId: 'u-me',
          username: 'You',
          role: 'mate',
          status: 'accepted',
          isMe: true,
        ),
      ],
    );

    final personalAcceptedData = PopPassData(
      planId: '0421-abcd-ef01',
      movieId: 101,
      movieTitle: 'Interstellar',
      startAt: DateTime.utc(2026, 11, 30, 19, 30),
      location: 'At home',
      planType: 'personal',
      hostId: 'u-me',
      hostUsername: 'alex',
      myStatus: 'accepted',
      myRole: 'host',
    );

    final canceledData = PopPassData(
      planId: '0421-abcd-ef01',
      movieId: 101,
      movieTitle: 'Interstellar',
      startAt: DateTime.utc(2026, 11, 29, 19, 30),
      planType: 'group',
      hostId: 'h-alex',
      hostUsername: 'alex',
      myStatus: 'canceled',
      myRole: 'mate',
    );

    setUp(() {
      mockRepo = MockTicketRepository();
      when(() => mockRepo.fetchTicketCards()).thenAnswer((_) async => []);
      when(() => mockRepo.respondInvite(any(), any()))
          .thenAnswer((_) async => const Ok(null));
      provider = TicketProvider(ticketRepository: mockRepo);
    });

    Widget createTestApp(String planId) {
      return ChangeNotifierProvider<TicketProvider>.value(
        value: provider,
        child: MaterialApp(
          home: PopPassScreen(planId: planId),
        ),
      );
    }

    testWidgets('Pending state renders ticket, mates, barcode, and Accept button works',
        (tester) async {
      when(() => mockRepo.fetchPopPassDetails('p-pending'))
          .thenAnswer((_) async => pendingGroupData);

      await tester.pumpWidget(createTestApp('p-pending'));
      await tester.pumpAndSettle();

      expect(find.text('Pop Pass'), findsOneWidget);
      expect(find.text('Interstellar'), findsOneWidget);
      expect(find.text('ADMIT · MATES'), findsOneWidget);
      expect(find.text('Cineplex Central'), findsOneWidget);
      expect(find.text('MATES'), findsOneWidget);
      expect(find.text('alex'), findsOneWidget);
      expect(find.text('Host'), findsOneWidget);
      expect(find.text('POP-0421-ALEX'), findsOneWidget);

      // Buttons
      final acceptBtn = find.text('Accept');
      final declineBtn = find.text('Decline');
      expect(acceptBtn, findsOneWidget);
      expect(declineBtn, findsOneWidget);

      // Tap Accept
      await tester.ensureVisible(acceptBtn);
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();
      verify(() => mockRepo.respondInvite('p-pending', true)).called(1);
    });

    testWidgets('Pending state Decline button calls respondInvite(false)',
        (tester) async {
      when(() => mockRepo.fetchPopPassDetails('p-pending'))
          .thenAnswer((_) async => pendingGroupData);

      await tester.pumpWidget(createTestApp('p-pending'));
      await tester.pumpAndSettle();

      final declineBtn = find.text('Decline');
      expect(declineBtn, findsOneWidget);

      await tester.ensureVisible(declineBtn);
      await tester.tap(declineBtn);
      await tester.pumpAndSettle();
      verify(() => mockRepo.respondInvite('p-pending', false)).called(1);
    });

    testWidgets('Accepted state shows notice without Accept/Decline buttons (Frame 10d)',
        (tester) async {
      when(() => mockRepo.fetchPopPassDetails('p-accepted'))
          .thenAnswer((_) async => acceptedGroupData);

      await tester.pumpWidget(createTestApp('p-accepted'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel dan Finish dilakukan di Pop Schedule'), findsOneWidget);
      expect(find.text('Accept'), findsNothing);
      expect(find.text('Decline'), findsNothing);
    });

    testWidgets('Personal plan displays ADMIT · ONE (Frame 10h)',
        (tester) async {
      when(() => mockRepo.fetchPopPassDetails('p-personal'))
          .thenAnswer((_) async => personalAcceptedData);

      await tester.pumpWidget(createTestApp('p-personal'));
      await tester.pumpAndSettle();

      expect(find.text('ADMIT · ONE'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);
      expect(find.text('Cancel dan Finish dilakukan di Pop Schedule'), findsOneWidget);
    });

    testWidgets('Canceled/Final state displays final note (Frames 10e, 10f, 10g)',
        (tester) async {
      when(() => mockRepo.fetchPopPassDetails('p-canceled'))
          .thenAnswer((_) async => canceledData);

      await tester.pumpWidget(createTestApp('p-canceled'));
      await tester.pumpAndSettle();

      expect(find.text('Status ini final dan tidak dapat diubah'), findsOneWidget);
      expect(find.text('Accept'), findsNothing);
      expect(find.text('Decline'), findsNothing);
    });

    testWidgets('Error state shows friendly message with retry button',
        (tester) async {
      when(() => mockRepo.fetchPopPassDetails('p-error'))
          .thenAnswer((_) async => null);

      await tester.pumpWidget(createTestApp('p-error'));
      await tester.pumpAndSettle();

      expect(find.text('Plan tidak ditemukan atau Anda tidak memiliki akses.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Now return valid data on retry
      when(() => mockRepo.fetchPopPassDetails('p-error'))
          .thenAnswer((_) async => pendingGroupData);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Interstellar'), findsOneWidget);
    });
  });
}
