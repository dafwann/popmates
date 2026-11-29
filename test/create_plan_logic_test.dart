import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:popmates/core/result/result.dart';
import 'package:popmates/data/models/movie.dart';
import 'package:popmates/data/models/profile.dart';
import 'package:popmates/data/supabase/plan_repository.dart';
import 'package:popmates/providers/create_plan_provider.dart';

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

  const myUser = Profile(id: 'user-self-123', username: 'daffa');
  const mateAlex = Profile(id: 'mate-alex-456', username: 'alex');
  const mateJamie = Profile(id: 'mate-jamie-789', username: 'jamie');

  setUp(() {
    mockPlanRepo = MockPlanRepository();
    provider = CreatePlanProvider(
      planRepository: mockPlanRepo,
      currentUserId: myUser.id,
      currentUsername: myUser.username,
    );
  });

  group('CreatePlanProvider Form Validation (FR-17, FR-18, frames 08a..08g)', () {
    test('Default initial state is disabled and Group type (08a)', () {
      expect(provider.planType, 'group');
      expect(provider.isGroup, isTrue);
      expect(provider.movie, isNull);
      expect(provider.selectedDate, isNull);
      expect(provider.selectedTime, isNull);
      expect(provider.taggedMates, isEmpty);
      expect(provider.isFormValid, isFalse);
    });

    test('Init with initialMovie sets movie from Bucket (FR-14 / 08b)', () {
      provider.init(initialMovie: testMovie);
      expect(provider.movie, equals(testMovie));
      expect(provider.isFormValid, isFalse); // Still missing date & time
    });

    test('Personal plan is valid when movie, date, and future time are set (FR-18 / 08g)', () {
      provider.setPlanType('personal');
      expect(provider.isPersonal, isTrue);

      provider.setMovie(testMovie);
      final futureDate = DateTime.now().add(const Duration(days: 2));
      provider.setDate(futureDate);
      provider.setTime(const TimeOfDay(hour: 19, minute: 30));

      expect(provider.isPastDateTime, isFalse);
      expect(provider.isFormValid, isTrue);
    });

    test('Past date & time is rejected and marks isPastDateTime = true (FR-17 / 08o)', () {
      provider.setPlanType('personal');
      provider.setMovie(testMovie);

      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      provider.setDate(yesterday);
      provider.setTime(const TimeOfDay(hour: 10, minute: 0));

      expect(provider.isPastDateTime, isTrue);
      expect(provider.isFormValid, isFalse);
    });

    test('Group plan requires at least 1 mate to be valid (FR-19 / 08h vs 08k)', () async {
      provider.setPlanType('group');
      provider.setMovie(testMovie);
      final futureDate = DateTime.now().add(const Duration(days: 2));
      provider.setDate(futureDate);
      provider.setTime(const TimeOfDay(hour: 20, minute: 0));

      // No mate tagged -> invalid
      expect(provider.taggedMates, isEmpty);
      expect(provider.isFormValid, isFalse);

      // Add 1 mate -> valid
      when(() => mockPlanRepo.findProfile('alex'))
          .thenAnswer((_) async => mateAlex);

      await provider.executeMateSearch('alex');
      provider.addSearchResultMate();

      expect(provider.taggedMates.length, 1);
      expect(provider.isFormValid, isTrue);
    });
  });

  group('CreatePlanProvider Tag Mates Logic (FR-19, frames 08h..08n)', () {
    test('Cannot add self as mate (08m)', () async {
      await provider.executeMateSearch('daffa');

      expect(provider.searchResult, isNull);
      expect(provider.mateError, 'Kamu tidak bisa menambahkan dirimu sendiri');
    });

    test('Username not found sets error message (08l)', () async {
      when(() => mockPlanRepo.findProfile('alexx')).thenAnswer((_) async => null);

      await provider.executeMateSearch('alexx');

      expect(provider.searchResult, isNull);
      expect(provider.mateError, 'Username "alexx" tidak ditemukan');
    });

    test('Exact match displays search result tile and tap adds chip (08j -> 08k)', () async {
      when(() => mockPlanRepo.findProfile('alex')).thenAnswer((_) async => mateAlex);

      await provider.executeMateSearch('alex');

      expect(provider.mateError, isNull);
      expect(provider.searchResult, equals(mateAlex));

      // User taps search result to add chip
      provider.addSearchResultMate();

      expect(provider.searchResult, isNull);
      expect(provider.mateQuery, isEmpty);
      expect(provider.taggedMates, contains(mateAlex));
      expect(provider.taggedMates.length, 1);
    });

    test('Duplicate mate is rejected (08n)', () async {
      when(() => mockPlanRepo.findProfile('alex')).thenAnswer((_) async => mateAlex);

      await provider.executeMateSearch('alex');
      provider.addSearchResultMate();
      expect(provider.taggedMates.length, 1);

      // Try searching alex again
      await provider.executeMateSearch('alex');

      expect(provider.searchResult, isNull);
      expect(provider.mateError, '@alex sudah ditambahkan');
    });

    test('Mate chip can be removed (08k)', () async {
      when(() => mockPlanRepo.findProfile('alex')).thenAnswer((_) async => mateAlex);
      when(() => mockPlanRepo.findProfile('jamie')).thenAnswer((_) async => mateJamie);

      await provider.executeMateSearch('alex');
      provider.addSearchResultMate();

      await provider.executeMateSearch('jamie');
      provider.addSearchResultMate();

      expect(provider.taggedMates.length, 2);

      // Remove alex
      provider.removeMate(mateAlex.id);
      expect(provider.taggedMates.length, 1);
      expect(provider.taggedMates.first, equals(mateJamie));
    });
  });

  group('CreatePlanProvider Save Plan (FR-20, frames 08p, 08q, 07l)', () {
    test('Save plan calls repository and returns true on success (07l)', () async {
      provider.setPlanType('personal');
      provider.setMovie(testMovie);
      final futureDate = DateTime.now().add(const Duration(days: 3));
      provider.setDate(futureDate);
      provider.setTime(const TimeOfDay(hour: 19, minute: 0));
      provider.setLocation('Studio XXI');
      provider.setNote('Popcorn large');

      when(() => mockPlanRepo.createPlan(
            movie: testMovie,
            type: 'personal',
            startAt: any(named: 'startAt'),
            location: 'Studio XXI',
            note: 'Popcorn large',
            mates: [],
          )).thenAnswer((_) async => const Ok('plan-uuid-999'));

      final success = await provider.savePlan();

      expect(success, isTrue);
      expect(provider.isSaving, isFalse);
      expect(provider.saveError, isNull);
      verify(() => mockPlanRepo.createPlan(
            movie: testMovie,
            type: 'personal',
            startAt: any(named: 'startAt'),
            location: 'Studio XXI',
            note: 'Popcorn large',
            mates: [],
          )).called(1);
    });

    test('Save plan failure retains form data and displays error (08q)', () async {
      provider.setPlanType('group');
      provider.setMovie(testMovie);
      final futureDate = DateTime.now().add(const Duration(days: 3));
      provider.setDate(futureDate);
      provider.setTime(const TimeOfDay(hour: 19, minute: 0));
      provider.setLocation('Cineplex Central');
      provider.setNote('Bring tissues');

      when(() => mockPlanRepo.findProfile('alex')).thenAnswer((_) async => mateAlex);
      await provider.executeMateSearch('alex');
      provider.addSearchResultMate();

      when(() => mockPlanRepo.createPlan(
            movie: testMovie,
            type: 'group',
            startAt: any(named: 'startAt'),
            location: any(named: 'location'),
            note: any(named: 'note'),
            mates: any(named: 'mates'),
          )).thenAnswer((_) async => const Err('Gagal menyimpan plan. Coba lagi.'));

      final success = await provider.savePlan();

      expect(success, isFalse);
      expect(provider.isSaving, isFalse);
      expect(provider.saveError, 'Gagal menyimpan plan. Coba lagi.');
      // Form fields retained
      expect(provider.movie, equals(testMovie));
      expect(provider.location, 'Cineplex Central');
      expect(provider.note, 'Bring tissues');
      expect(provider.taggedMates.length, 1);
    });
  });
}
