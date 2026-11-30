import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:popmates/core/result/result.dart';
import 'package:popmates/core/router.dart';
import 'package:popmates/core/validators.dart';
import 'package:popmates/data/models/profile.dart';
import 'package:popmates/data/supabase/auth_repository.dart';
import 'package:popmates/providers/auth_provider.dart';
import 'package:popmates/ui/screens/login/login_screen.dart';
import 'package:popmates/ui/screens/pilih_username/pilih_username_screen.dart';
import 'package:popmates/ui/widgets/pill_button.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class FakeUser extends Fake implements User {
  FakeUser({required this.id, this.email});

  @override
  final String id;

  @override
  final String? email;
}

void main() {
  group('Router Redirect Logic (computeAuthRedirect)', () {
    test('initializing redirects everything except /splash to /splash', () {
      expect(
        computeAuthRedirect(
          status: AuthStatus.initializing,
          matchedLocation: Routes.login,
        ),
        Routes.splash,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.initializing,
          matchedLocation: Routes.popping,
        ),
        Routes.splash,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.initializing,
          matchedLocation: Routes.splash,
        ),
        isNull,
      );
    });

    test('unauthenticated redirects to /login', () {
      expect(
        computeAuthRedirect(
          status: AuthStatus.unauthenticated,
          matchedLocation: Routes.popping,
        ),
        Routes.login,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.unauthenticated,
          matchedLocation: Routes.pilihUsername,
        ),
        Routes.login,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.unauthenticated,
          matchedLocation: Routes.login,
        ),
        isNull,
      );
    });

    test('needsUsername redirects to /pilih-username', () {
      expect(
        computeAuthRedirect(
          status: AuthStatus.needsUsername,
          matchedLocation: Routes.login,
        ),
        Routes.pilihUsername,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.needsUsername,
          matchedLocation: Routes.popping,
        ),
        Routes.pilihUsername,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.needsUsername,
          matchedLocation: Routes.pilihUsername,
        ),
        isNull,
      );
    });

    test('authenticated redirects from auth/splash to /popping and allows app routes', () {
      expect(
        computeAuthRedirect(
          status: AuthStatus.authenticated,
          matchedLocation: Routes.splash,
        ),
        Routes.popping,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.authenticated,
          matchedLocation: Routes.login,
        ),
        Routes.popping,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.authenticated,
          matchedLocation: Routes.pilihUsername,
        ),
        Routes.popping,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.authenticated,
          matchedLocation: Routes.bucket,
        ),
        isNull,
      );
      expect(
        computeAuthRedirect(
          status: AuthStatus.authenticated,
          matchedLocation: Routes.profile,
        ),
        isNull,
      );
    });
  });

  group('AuthProvider Unit Tests', () {
    late MockAuthRepository mockRepo;
    late AuthProvider provider;

    setUp(() {
      mockRepo = MockAuthRepository();
      when(() => mockRepo.onAuthStateChange).thenAnswer((_) => const Stream.empty());
      when(() => mockRepo.currentUser).thenReturn(null);
      provider = AuthProvider(
        authRepository: mockRepo,
        autoInit: false,
        random: Random(7),
      );
    });

    tearDown(() {
      provider.dispose();
    });

    test('signInWithGoogle sets loading state then authenticated when profile exists', () async {
      final completer = Completer<Result<User>>();
      final user = FakeUser(id: 'u-1', email: 'alex@gmail.com');
      const profile = Profile(id: 'u-1', username: 'alex', email: 'alex@gmail.com');

      when(() => mockRepo.signInWithGoogle()).thenAnswer((_) => completer.future);
      when(() => mockRepo.fetchCurrentProfile()).thenAnswer((_) async => profile);

      final future = provider.signInWithGoogle();
      expect(provider.isSigningIn, isTrue);
      expect(provider.loginError, isNull);

      completer.complete(Ok(user));
      final ok = await future;

      expect(ok, isTrue);
      expect(provider.isSigningIn, isFalse);
      expect(provider.status, AuthStatus.authenticated);
      expect(provider.profile?.username, 'alex');
    });

    test('signInWithGoogle goes to needsUsername when profile does not exist', () async {
      final user = FakeUser(id: 'u-2', email: 'newuser@gmail.com');
      when(() => mockRepo.signInWithGoogle()).thenAnswer((_) async => Ok(user));
      when(() => mockRepo.fetchCurrentProfile()).thenAnswer((_) async => null);

      final ok = await provider.signInWithGoogle();

      expect(ok, isTrue);
      expect(provider.status, AuthStatus.needsUsername);
      expect(provider.profile, isNull);
    });

    test('signInWithGoogle sets friendly error when account picker cancelled', () async {
      when(() => mockRepo.signInWithGoogle()).thenAnswer(
        (_) async => const Err('Pemilih akun dibatalkan. Pilih akun Google untuk melanjutkan.'),
      );

      final ok = await provider.signInWithGoogle();

      expect(ok, isFalse);
      expect(provider.isSigningIn, isFalse);
      expect(provider.loginError, contains('dibatalkan'));
    });

    test('signInWithGoogle sets friendly error on network failure', () async {
      when(() => mockRepo.signInWithGoogle()).thenAnswer(
        (_) async => const Err('Gagal terhubung ke jaringan. Periksa koneksi internetmu lalu coba lagi.'),
      );

      final ok = await provider.signInWithGoogle();

      expect(ok, isFalse);
      expect(provider.loginError, contains('jaringan'));
    });

    test('submitUsername handles username_taken with friendly error and alternative', () async {
      when(() => mockRepo.createProfile('alex')).thenAnswer(
        (_) async => const Err('username_taken'),
      );
      when(() => mockRepo.isUsernameAvailable(any())).thenAnswer(
        (_) async => const Ok(true),
      );

      final ok = await provider.submitUsername('alex');

      expect(ok, isFalse);
      expect(provider.usernameCheckState, UsernameCheckState.taken);
      expect(provider.saveUsernameError, contains('already taken'));
      expect(provider.suggestedAlternative, isNotNull);
      expect(provider.suggestedAlternative!.length, lessThanOrEqualTo(15));
      expect(Validators.validateUsername(provider.suggestedAlternative), isNull);
    });

    test('prepareInitialUsernameSuggestion appends digits if base is taken', () async {
      final user = FakeUser(id: 'u-3', email: 'alex@gmail.com');
      when(() => mockRepo.currentUser).thenReturn(user);
      when(() => mockRepo.isUsernameAvailable('alex')).thenAnswer((_) async => const Ok(false));
      when(() => mockRepo.isUsernameAvailable(any(that: isNot('alex'))))
          .thenAnswer((_) async => const Ok(true));

      final suggestion = await provider.prepareInitialUsernameSuggestion();

      expect(suggestion.startsWith('alex'), isTrue);
      expect(suggestion, isNot('alex'));
      expect(suggestion.length, lessThanOrEqualTo(15));
      expect(Validators.validateUsername(suggestion), isNull);
      expect(provider.usernameCheckState, UsernameCheckState.available);
    });
  });

  group('LoginScreen Widget Tests (SRS v2.1)', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository();
      when(() => mockRepo.onAuthStateChange).thenAnswer((_) => const Stream.empty());
      when(() => mockRepo.currentUser).thenReturn(null);
    });

    Widget buildLoginApp(AuthProvider auth) {
      return ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      );
    }

    testWidgets('Renders Popmates title and single Google button without email/password/Register',
        (tester) async {
      final auth = AuthProvider(authRepository: mockRepo, autoInit: false);
      addTearDown(auth.dispose);

      await tester.pumpWidget(buildLoginApp(auth));

      expect(find.text('Popmates'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Register'), findsNothing);
      expect(find.text('Lupa password?'), findsNothing);
    });

    testWidgets('Shows loading state and disables button during sign-in', (tester) async {
      final completer = Completer<Result<User>>();
      when(() => mockRepo.signInWithGoogle()).thenAnswer((_) => completer.future);

      final auth = AuthProvider(authRepository: mockRepo, autoInit: false);
      addTearDown(auth.dispose);

      await tester.pumpWidget(buildLoginApp(auth));

      await tester.tap(find.text('Continue with Google'));
      await tester.pump();

      expect(find.text('Connecting to Google...'), findsOneWidget);
      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);

      completer.complete(const Err('Pemilih akun dibatalkan.'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Pemilih akun dibatalkan.'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      final enabledButton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(enabledButton.onPressed, isNotNull);
    });
  });

  group('PilihUsernameScreen Widget Tests (SRS v2.1)', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository();
      when(() => mockRepo.onAuthStateChange).thenAnswer((_) => const Stream.empty());
    });

    Widget buildPilihUsernameApp(AuthProvider auth) {
      return ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const MaterialApp(
          home: PilihUsernameScreen(),
        ),
      );
    }

    testWidgets('Pre-fills suggestion from email and enables Simpan when available',
        (tester) async {
      final user = FakeUser(id: 'u-1', email: 'daffa.pop@gmail.com');
      when(() => mockRepo.currentUser).thenReturn(user);
      when(() => mockRepo.isUsernameAvailable('daffapop'))
          .thenAnswer((_) async => const Ok(true));

      final auth = AuthProvider(authRepository: mockRepo, autoInit: false);
      addTearDown(auth.dispose);

      await tester.pumpWidget(buildPilihUsernameApp(auth));
      await tester.pumpAndSettle();

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, 'daffapop');
      expect(find.text('Username is available'), findsOneWidget);

      final saveBtn = tester.widget<PillButton>(
        find.widgetWithText(PillButton, 'Save'),
      );
      expect(saveBtn.onPressed, isNotNull);
    });

    testWidgets('Shows taken status and disables Simpan when entered username is taken',
        (tester) async {
      final user = FakeUser(id: 'u-1', email: 'daffa@gmail.com');
      when(() => mockRepo.currentUser).thenReturn(user);
      when(() => mockRepo.isUsernameAvailable('daffa'))
          .thenAnswer((_) async => const Ok(true));
      when(() => mockRepo.isUsernameAvailable('alex'))
          .thenAnswer((_) async => const Ok(false));

      final auth = AuthProvider(authRepository: mockRepo, autoInit: false);
      addTearDown(auth.dispose);

      await tester.pumpWidget(buildPilihUsernameApp(auth));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'alex');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(find.text('Username is already taken'), findsOneWidget);
      final saveBtn = tester.widget<PillButton>(
        find.widgetWithText(PillButton, 'Save'),
      );
      expect(saveBtn.onPressed, isNull);
    });
  });
}
