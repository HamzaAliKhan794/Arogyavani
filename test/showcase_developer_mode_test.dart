import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:arogyavani/core/router/app_router.dart';
import 'package:arogyavani/features/auth/data/auth_repository.dart';
import 'package:arogyavani/features/auth/data/fake_auth_remote_data_source.dart';
import 'package:arogyavani/features/auth/models/auth_state.dart';
import 'package:arogyavani/features/auth/models/user_role.dart';
import 'package:arogyavani/features/auth/providers/auth_provider.dart';
import 'package:arogyavani/features/auth/views/phone_auth_screen.dart';
import 'package:arogyavani/core/storage/token_storage_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class _InMemorySecureStorage implements FlutterSecureStorage {
  final Map<String, String> _data = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) {
      _data[key] = value;
    } else {
      _data.remove(key);
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _data[key];
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Developer Mode / Showcase Authentication Tests', () {
    late TokenStorageService tokenStorage;
    late FakeAuthRemoteDataSource fakeRemote;
    late AuthRepository authRepo;

    setUp(() {
      tokenStorage = TokenStorageService(storage: _InMemorySecureStorage());
      fakeRemote = FakeAuthRemoteDataSource();
      authRepo = AuthRepository(
        remoteDataSource: fakeRemote,
        tokenStorage: tokenStorage,
      );
    });

    test('1. AuthNotifier enterDeveloperModeShowcase establishes showcase session', () async {
      final container = ProviderContainer(
        overrides: [
          authRemoteDataSourceProvider.overrideWithValue(fakeRemote),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          authRepositoryProvider.overrideWithValue(authRepo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authProvider.notifier);
      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(container.read(authProvider).isShowcaseMode, isFalse);

      final success = await notifier.enterDeveloperModeShowcase(role: UserRole.patient);
      expect(success, isTrue);

      final state = container.read(authProvider);
      expect(state.status, AuthStatus.authenticated);
      expect(state.isAuthenticated, isTrue);
      expect(state.isShowcaseMode, isTrue);
      expect(state.user, isNotNull);
      expect(state.user!.id, '00000000-0000-4000-a000-000000000001');
      expect(state.user!.isShowcase, isTrue);

      // Verify token is securely stored
      final storedToken = await tokenStorage.getAccessToken();
      expect(storedToken, 'mock.showcase.jwt.token');

      // Test sign out resets showcase mode
      await notifier.signOut();
      final signedOutState = container.read(authProvider);
      expect(signedOutState.isAuthenticated, isFalse);
      expect(signedOutState.isShowcaseMode, isFalse);
      expect(await tokenStorage.getAccessToken(), isNull);
    });

    test('2. AuthNotifier enterDeveloperModeShowcase supports doctor role', () async {
      final container = ProviderContainer(
        overrides: [
          authRemoteDataSourceProvider.overrideWithValue(fakeRemote),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          authRepositoryProvider.overrideWithValue(authRepo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authProvider.notifier);
      final success = await notifier.enterDeveloperModeShowcase(role: UserRole.doctor);
      expect(success, isTrue);

      final state = container.read(authProvider);
      expect(state.status, AuthStatus.authenticated);
      expect(state.role, UserRole.doctor);
      expect(state.user!.id, '00000000-0000-4000-a000-000000000002');
      expect(state.user!.role, 'doctor');
      expect(state.isShowcaseMode, isTrue);
    });

    testWidgets('3. PhoneAuthScreen renders Developer Mode Showcase button', (tester) async {
      final container = ProviderContainer(
        overrides: [
          authRemoteDataSourceProvider.overrideWithValue(fakeRemote),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          authRepositoryProvider.overrideWithValue(authRepo),
        ],
      );
      addTearDown(container.dispose);

      final router = GoRouter(
        initialLocation: '/phone-auth',
        routes: [
          GoRoute(
            path: '/phone-auth',
            builder: (context, state) => const PhoneAuthScreen(),
          ),
          GoRoute(
            path: AppRoutes.patientDashboard,
            builder: (context, state) => const Scaffold(body: Text('Patient Dashboard')),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Developer Mode Showcase button exists
      final devButton = find.byKey(const Key('developer_mode_showcase_button'));
      expect(devButton, findsOneWidget);
      expect(find.text('Developer Mode – Enter Showcase'), findsOneWidget);

      // Scroll to button and tap Developer Mode button
      await tester.ensureVisible(devButton);
      await tester.pumpAndSettle();
      await tester.tap(devButton);
      await tester.pumpAndSettle();

      // Verify showcase mode is activated in authProvider
      expect(container.read(authProvider).isShowcaseMode, isTrue);
      expect(container.read(authProvider).isAuthenticated, isTrue);
    });

    test('4. Existing standard OTP flow remains untouched and operational', () async {
      final container = ProviderContainer(
        overrides: [
          authRemoteDataSourceProvider.overrideWithValue(fakeRemote),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          authRepositoryProvider.overrideWithValue(authRepo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authProvider.notifier);
      final sendSuccess = await notifier.sendOtp('9955739705');
      expect(sendSuccess, isTrue);
      expect(container.read(authProvider).status, AuthStatus.awaitingOtp);
      expect(container.read(authProvider).isShowcaseMode, isFalse);

      final verifySuccess = await notifier.verifyOtp('123456');
      expect(verifySuccess, isTrue);
      expect(container.read(authProvider).status, AuthStatus.authenticated);
      expect(container.read(authProvider).isShowcaseMode, isFalse);
    });
  });
}
