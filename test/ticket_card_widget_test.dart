import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/models/ticket_card.dart';
import 'package:popmates/ui/widgets/ticket_card_widget.dart';

void main() {
  group('TicketCardWidget Tests', () {
    testWidgets('Renders accepted card with Cancel and Finish buttons', (tester) async {
      bool cancelTapped = false;
      bool finishTapped = false;

      // Start time in the past relative to now so finish is active
      final pastStart = DateTime.now().toUtc().subtract(const Duration(hours: 1));

      final ticket = TicketCard(
        planId: 'plan-1',
        userId: 'user-1',
        role: 'host',
        status: 'accepted',
        planType: 'group',
        startAt: pastStart,
        location: 'Studio XXI',
        hostId: 'user-1',
        movieId: 693134,
        movieTitle: 'Dune: Part Two',
        reviewed: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TicketCardWidget(
              ticket: ticket,
              isScheduleContext: true,
              onCancel: () => cancelTapped = true,
              onFinish: () => finishTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Dune: Part Two'), findsOneWidget);
      expect(find.text('Studio XXI'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Finish'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      expect(cancelTapped, isTrue);

      await tester.tap(find.text('Finish'));
      expect(finishTapped, isTrue);
    });

    testWidgets('Renders accepted card with future startAt showing hint and disabled Finish', (tester) async {
      bool finishTapped = false;

      // Start time far in future
      final futureStart = DateTime.now().toUtc().add(const Duration(days: 2));

      final ticket = TicketCard(
        planId: 'plan-2',
        userId: 'user-1',
        role: 'host',
        status: 'accepted',
        planType: 'personal',
        startAt: futureStart,
        location: 'At home',
        hostId: 'user-1',
        movieId: 1022789,
        movieTitle: 'Inside Out 2',
        reviewed: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TicketCardWidget(
              ticket: ticket,
              isScheduleContext: true,
              onFinish: () => finishTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Inside Out 2'), findsOneWidget);
      expect(find.text('Tersedia mulai jam tayang'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tapping disabled finish should NOT trigger callback
      await tester.tap(find.text('Finish'));
      expect(finishTapped, isFalse);
    });

    testWidgets('Renders finished card with Review button when not reviewed', (tester) async {
      bool reviewTapped = false;

      final ticket = TicketCard(
        planId: 'plan-3',
        userId: 'user-1',
        role: 'mate',
        status: 'finished',
        planType: 'group',
        startAt: DateTime.utc(2026, 11, 22, 18, 0),
        location: 'Cineplex Central',
        hostId: 'user-2',
        movieId: 569094,
        movieTitle: 'Spider-Verse',
        reviewed: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TicketCardWidget(
              ticket: ticket,
              isScheduleContext: true,
              onReview: () => reviewTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Spider-Verse'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
      expect(find.text('Finish'), findsNothing);

      await tester.tap(find.text('Review'));
      expect(reviewTapped, isTrue);
    });
  });
}
