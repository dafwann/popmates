import 'package:flutter_test/flutter_test.dart';
import 'package:popmates/data/models/ticket_card.dart';

void main() {
  group('TicketCard Model Test', () {
    test('fromJson parses typical Supabase ticket_cards row correctly', () {
      final json = {
        'plan_id': '11111111-2222-3333-4444-555555555555',
        'user_id': 'aaaa-bbbb-cccc-dddd',
        'role': 'host',
        'status': 'accepted',
        'finished_at': null,
        'responded_at': '2026-11-20T10:00:00Z',
        'type': 'group',
        'start_at': '2026-11-28T18:00:00Z',
        'location': 'Studio XXI',
        'note': 'Bring popcorn',
        'host_id': 'aaaa-bbbb-cccc-dddd',
        'movie_id': 693134,
        'title': 'Dune: Part Two',
        'poster_path': '/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg',
        'release_date': '2024-03-01',
        'reviewed': false,
      };

      final ticket = TicketCard.fromJson(json);

      expect(ticket.planId, '11111111-2222-3333-4444-555555555555');
      expect(ticket.userId, 'aaaa-bbbb-cccc-dddd');
      expect(ticket.role, 'host');
      expect(ticket.status, 'accepted');
      expect(ticket.finishedAt, isNull);
      expect(ticket.respondedAt, DateTime.utc(2026, 11, 20, 10, 0));
      expect(ticket.planType, 'group');
      expect(ticket.startAt, DateTime.utc(2026, 11, 28, 18, 0));
      expect(ticket.location, 'Studio XXI');
      expect(ticket.note, 'Bring popcorn');
      expect(ticket.hostId, 'aaaa-bbbb-cccc-dddd');
      expect(ticket.movieId, 693134);
      expect(ticket.movieTitle, 'Dune: Part Two');
      expect(ticket.posterPath, '/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg');
      expect(ticket.releaseDate, '2024-03-01');
      expect(ticket.reviewed, isFalse);
      expect(ticket.releaseYear, '2024');
      expect(ticket.posterUrl(), 'https://image.tmdb.org/t/p/w342/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg');
    });

    test('fromJson handles null poster_path, null location, and finished status', () {
      final json = {
        'plan_id': '22222222-2222-3333-4444-555555555555',
        'user_id': 'aaaa-bbbb-cccc-dddd',
        'role': 'mate',
        'status': 'finished',
        'finished_at': '2026-11-28T20:30:00Z',
        'responded_at': null,
        'type': 'personal',
        'start_at': '2026-11-28T18:00:00Z',
        'location': null,
        'note': null,
        'host_id': 'xxxx-yyyy-zzzz',
        'movie_id': 157336,
        'title': 'Interstellar',
        'poster_path': null,
        'release_date': null,
        'reviewed': true,
      };

      final ticket = TicketCard.fromJson(json);

      expect(ticket.status, 'finished');
      expect(ticket.finishedAt, DateTime.utc(2026, 11, 28, 20, 30));
      expect(ticket.planType, 'personal');
      expect(ticket.location, isNull);
      expect(ticket.posterUrl(), isNull);
      expect(ticket.releaseYear, isNull);
      expect(ticket.reviewed, isTrue);
    });
  });
}
