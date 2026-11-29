import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/core/ticket_rules.dart';

void main() {
  group('computeTicketActions', () {
    final startAt = DateTime.utc(2026, 11, 28, 18, 0);

    test('Accepted ticket before start_at: cancel active, finish disabled with hint', () {
      final nowBefore = DateTime.utc(2026, 11, 28, 17, 0);
      final actions = computeTicketActions(
        status: 'accepted',
        startAt: startAt,
        reviewed: false,
        now: nowBefore,
        isScheduleContext: true,
      );

      expect(actions.cancelEnabled, isTrue);
      expect(actions.finishEnabled, isFalse);
      expect(actions.finishHintVisible, isTrue);
      expect(actions.finishVisible, isTrue);
      expect(actions.reviewVisible, isFalse);
      expect(actions.acceptDeclineVisible, isFalse);
    });

    test('Accepted ticket at or after start_at: cancel active, finish enabled without hint', () {
      final nowAfter = DateTime.utc(2026, 11, 28, 18, 1);
      final actions = computeTicketActions(
        status: 'accepted',
        startAt: startAt,
        reviewed: false,
        now: nowAfter,
        isScheduleContext: true,
      );

      expect(actions.cancelEnabled, isTrue);
      expect(actions.finishEnabled, isTrue);
      expect(actions.finishHintVisible, isFalse);
      expect(actions.finishVisible, isTrue);
      expect(actions.reviewVisible, isFalse);
      expect(actions.acceptDeclineVisible, isFalse);
    });

    test('Finished ticket not yet reviewed: Review button visible, cancel/finish hidden', () {
      final now = DateTime.utc(2026, 11, 29, 10, 0);
      final actions = computeTicketActions(
        status: 'finished',
        startAt: startAt,
        reviewed: false,
        now: now,
        isScheduleContext: true,
      );

      expect(actions.cancelEnabled, isFalse);
      expect(actions.finishEnabled, isFalse);
      expect(actions.finishVisible, isFalse);
      expect(actions.reviewVisible, isTrue);
      expect(actions.acceptDeclineVisible, isFalse);
    });

    test('Finished ticket already reviewed: Review button hidden', () {
      final now = DateTime.utc(2026, 11, 29, 10, 0);
      final actions = computeTicketActions(
        status: 'finished',
        startAt: startAt,
        reviewed: true,
        now: now,
        isScheduleContext: true,
      );

      expect(actions.reviewVisible, isFalse);
      expect(actions.cancelEnabled, isFalse);
      expect(actions.finishVisible, isFalse);
    });

    test('Pending ticket in Schedule context: no buttons visible', () {
      final now = DateTime.utc(2026, 11, 28, 10, 0);
      final actions = computeTicketActions(
        status: 'pending',
        startAt: startAt,
        reviewed: false,
        now: now,
        isScheduleContext: true,
      );

      expect(actions.acceptDeclineVisible, isFalse);
      expect(actions.cancelEnabled, isFalse);
      expect(actions.finishVisible, isFalse);
      expect(actions.reviewVisible, isFalse);
    });

    test('Pending ticket in Ticket Box context: Accept & Decline buttons visible', () {
      final now = DateTime.utc(2026, 11, 28, 10, 0);
      final actions = computeTicketActions(
        status: 'pending',
        startAt: startAt,
        reviewed: false,
        now: now,
        isScheduleContext: false,
      );

      expect(actions.acceptDeclineVisible, isTrue);
      expect(actions.cancelEnabled, isFalse);
      expect(actions.finishVisible, isFalse);
      expect(actions.reviewVisible, isFalse);
    });

    test('Declined and Canceled tickets have no active actions', () {
      final now = DateTime.utc(2026, 11, 28, 10, 0);
      for (final st in ['declined', 'canceled', 'unknown']) {
        final actions = computeTicketActions(
          status: st,
          startAt: startAt,
          reviewed: false,
          now: now,
          isScheduleContext: true,
        );
        expect(actions.cancelEnabled, isFalse);
        expect(actions.finishVisible, isFalse);
        expect(actions.reviewVisible, isFalse);
        expect(actions.acceptDeclineVisible, isFalse);
      }
    });
  });

  group('filterForSchedule', () {
    final tickets = [
      {'id': '1', 'status': 'accepted', 'reviewed': false},
      {'id': '2', 'status': 'finished', 'reviewed': false},
      {'id': '3', 'status': 'finished', 'reviewed': true},
      {'id': '4', 'status': 'pending', 'reviewed': false},
      {'id': '5', 'status': 'declined', 'reviewed': false},
      {'id': '6', 'status': 'canceled', 'reviewed': false},
    ];

    test('Only retains accepted and finished-unreviewed tickets', () {
      final result = filterForSchedule<Map<String, dynamic>>(
        tickets,
        (t) => t['status'] as String,
        (t) => t['reviewed'] as bool,
      );

      final ids = result.map((t) => t['id']).toList();
      expect(ids, equals(['1', '2']));
    });
  });
}
