import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/services/system/supabase_service.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/notifications/application/push_device_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

// Mocks
class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockPushDeviceService extends Mock implements PushDeviceService {}

void main() {
  late MockSupabaseClient mockSupabaseClient;
  late MockGoTrueClient mockGoTrueClient;
  late AuthService authService;
  late StreamController<AuthState> authStateController;
  late MockPushDeviceService pushDevice;

  final testUser = User(
    id: 'test-id',
    appMetadata: {},
    userMetadata: {},
    aud: '',
    createdAt: '',
  );

  final testSession = Session(
    accessToken: 'test-token',
    tokenType: 'bearer',
    user: testUser,
  );

  setUp(() {
    mockSupabaseClient = MockSupabaseClient();
    mockGoTrueClient = MockGoTrueClient();
    authStateController = StreamController<AuthState>.broadcast();
    pushDevice = MockPushDeviceService();
    when(() => pushDevice.forgetBeforeSignOut()).thenAnswer((_) async {});

    // Stub the auth property of the client
    when(() => mockSupabaseClient.auth).thenReturn(mockGoTrueClient);

    // Stub onAuthStateChange
    when(
      () => mockGoTrueClient.onAuthStateChange,
    ).thenAnswer((_) => authStateController.stream);
  });

  tearDown(() {
    authStateController.close();
  });

  /// The app's auth notifier, reading the mocked Supabase client.
  AuthService start() {
    final container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        supabaseClientProvider.overrideWithValue(mockSupabaseClient),
        pushDeviceServiceProvider.overrideWithValue(pushDevice),
      ],
    );
    addTearDown(container.dispose);
    return container.read(authProvider.notifier);
  }

  group('AuthService Initialization', () {
    test('initializes with no user when session is null', () {
      when(() => mockGoTrueClient.currentSession).thenReturn(null);

      authService = start();

      expect(authService.state, const AsyncValue<User?>.data(null));
    });

    test('initializes with current user when session exists', () {
      when(() => mockGoTrueClient.currentSession).thenReturn(testSession);

      authService = start();

      expect(authService.state, AsyncValue<User?>.data(testUser));
    });

    test('updates state when onAuthStateChange emits', () async {
      when(() => mockGoTrueClient.currentSession).thenReturn(null);

      authService = start();

      // Verify initial state
      expect(authService.state, const AsyncValue<User?>.data(null));

      // Emit new state
      authStateController.add(AuthState(AuthChangeEvent.signedIn, testSession));

      // Wait for stream to process
      await Future.delayed(Duration.zero);

      expect(authService.state, AsyncValue<User?>.data(testUser));
    });

    test(
      'updates state to null when onAuthStateChange emits signedOut',
      () async {
        when(() => mockGoTrueClient.currentSession).thenReturn(testSession);

        authService = start();

        // Verify initial state
        expect(authService.state, AsyncValue<User?>.data(testUser));

        // Emit signed out state
        authStateController.add(AuthState(AuthChangeEvent.signedOut, null));

        // Wait for stream to process
        await Future.delayed(Duration.zero);

        expect(authService.state, const AsyncValue<User?>.data(null));
      },
    );
  });

  group('AuthService signIn', () {
    setUp(() {
      when(() => mockGoTrueClient.currentSession).thenReturn(null);
      authService = start();
    });

    test('successfully signs in and updates state via stream', () async {
      when(
        () => mockGoTrueClient.signInWithPassword(
          email: 'test@test.com',
          password: 'password',
        ),
      ).thenAnswer(
        (_) async => AuthResponse(user: testUser, session: testSession),
      );

      final future = authService.signIn('test@test.com', 'password');

      // No loading state while waiting: it would replace the login screen
      // with a spinner and lose its error message (REV-52).
      expect(authService.state, const AsyncValue<User?>.data(null));

      await future;

      verify(
        () => mockGoTrueClient.signInWithPassword(
          email: 'test@test.com',
          password: 'password',
        ),
      ).called(1);
    });

    test('handles sign in failure', () async {
      final authException = AuthException('Invalid credentials');

      when(
        () => mockGoTrueClient.signInWithPassword(
          email: 'test@test.com',
          password: 'wrong_password',
        ),
      ).thenThrow(authException);

      when(() => mockGoTrueClient.currentUser).thenReturn(null);

      expect(
        () => authService.signIn('test@test.com', 'wrong_password'),
        throwsA(
          isA<AuthFailure>().having((f) => f.cause, 'cause', authException),
        ),
      );

      // The state is reset; the failure carries the reason.
      await Future.delayed(Duration.zero);
      expect(authService.state.value, null);
    });
  });

  group('AuthService signOut', () {
    setUp(() {
      when(() => mockGoTrueClient.currentSession).thenReturn(testSession);
      authService = start();
    });

    test('successfully signs out', () async {
      when(() => mockGoTrueClient.signOut()).thenAnswer((_) async {});

      final future = authService.signOut();

      expect(authService.state, const AsyncValue<User?>.loading());

      await future;

      // The device leaves the server's list while its owner is signed in.
      verifyInOrder([
        () => pushDevice.forgetBeforeSignOut(),
        () => mockGoTrueClient.signOut(),
      ]);
    });
  });
}
