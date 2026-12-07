import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis_auth/googleapis_auth.dart' as gapis;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/auth/auth_bloc.dart';
import 'package:universal_ledger/blocs/auth/auth_event.dart';
import 'package:universal_ledger/blocs/auth/auth_state.dart';
import 'package:universal_ledger/blocs/cloud_backup/cloud_backup_bloc.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/models/auth_user.dart';
import 'package:universal_ledger/models/drive_backup_file.dart';
import 'package:universal_ledger/blocs/logs/logs_bloc.dart';
import 'package:universal_ledger/blocs/logs/logs_state.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_bloc.dart';
import 'package:universal_ledger/blocs/repetitive_logs/repetitive_logs_state.dart';
import 'package:universal_ledger/blocs/templates/templates_bloc.dart';
import 'package:universal_ledger/blocs/templates/templates_state.dart';
import 'package:universal_ledger/blocs/settings/settings_bloc.dart';
import 'package:universal_ledger/screens/home/home_screen.dart';
import 'package:universal_ledger/screens/settings/cloud_sync_settings_screen.dart';
import 'package:universal_ledger/screens/settings/settings_screen.dart';
import 'package:universal_ledger/services/auth/auth_service.dart';
import 'package:universal_ledger/services/auth/drive_token_service.dart';
import 'package:universal_ledger/services/backup/auto_backup_scheduler.dart';
import 'package:universal_ledger/services/backup/google_drive_backup_service.dart';
import 'package:universal_ledger/services/backup/local_backup_service.dart';
import 'package:universal_ledger/services/preferences/preferences_service.dart';
import 'package:universal_ledger/theme/app_theme.dart';

// --- Test Fakes & Mocks ---

class FakeAuthService implements AuthService {
  AuthUser? simulatedUser;
  bool shouldFailSignIn = false;

  FakeAuthService({this.simulatedUser});

  @override
  AuthUser? get currentUser => simulatedUser;

  @override
  Future<void> initialize() async {}

  @override
  Future<AuthUser?> checkCurrentUser() async {
    return simulatedUser;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    if (shouldFailSignIn) {
      throw Exception('Network error during Google sign-in');
    }
    simulatedUser = const AuthUser(
      id: 'test-user-123',
      email: 'alex.rivera@gmail.com',
      displayName: 'Alex Rivera',
      photoUrl: null,
    );
    return simulatedUser!;
  }

  @override
  Future<void> signOut() async {
    simulatedUser = null;
  }

  @override
  Future<gapis.AuthClient?> getDriveAuthClient({bool allowInteractive = false}) async {
    return null;
  }
}

class InMemorySecureTokenStore implements SecureTokenStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

class FakeGoogleDriveBackupService extends Fake implements GoogleDriveBackupService {
  @override
  final AuthService authService;
  List<DriveBackupFile> backups;
  bool shouldFailUpload = false;
  bool shouldFailRestore = false;
  bool shouldThrowReauthOnList = false;
  String? lastDeletedId;
  String? lastRestoredId;
  int? lastPrunedMaxKeep;
  int listBackupsCallCount = 0;

  FakeGoogleDriveBackupService({
    AuthService? authService,
    List<DriveBackupFile>? initialBackups,
  })  : authService = authService ??
            FakeAuthService(
              simulatedUser: const AuthUser(
                id: 'test-user',
                email: 'test@gmail.com',
                displayName: 'Test User',
              ),
            ),
        backups = initialBackups ?? [];

  @override
  Future<List<DriveBackupFile>> listBackups({bool allowInteractive = false}) async {
    listBackupsCallCount++;
    if (shouldThrowReauthOnList) {
      throw const DriveReauthRequiredException('Reauth required');
    }
    return List.from(backups);
  }

  @override
  Future<DriveBackupFile> uploadBackup({
    required AppDatabase db,
    bool allowInteractive = false,
  }) async {
    if (shouldFailUpload) {
      throw Exception('Drive quota exceeded');
    }
    final newBackup = DriveBackupFile(
      id: 'drive-file-${DateTime.now().millisecondsSinceEpoch}',
      name: 'vidha_backup_test.sqlite',
      sizeBytes: 154200,
      createdAt: DateTime.now(),
      categoryCount: 5,
      logCount: 88,
    );
    backups.insert(0, newBackup);
    return newBackup;
  }

  @override
  Future<RestoreResult> restoreBackup({
    required String fileId,
    required AppDatabase db,
    bool allowInteractive = false,
  }) async {
    lastRestoredId = fileId;
    if (shouldFailRestore) {
      return const RestoreResult(
        isSuccess: false,
        errorMessage: 'Corrupt snapshot file.',
      );
    }
    return RestoreResult(
      isSuccess: true,
      restoredMetadata: LocalBackupMetadata(
        filePath: '/test/restore.sqlite',
        fileName: 'restore.sqlite',
        fileSizeBytes: 154200,
        modifiedAt: DateTime.now(),
        templateCount: 5,
        logCount: 88,
        tagCount: 4,
        repetitiveLogCount: 1,
        isValid: true,
      ),
    );
  }

  @override
  Future<void> deleteBackup({
    required String fileId,
    bool allowInteractive = false,
  }) async {
    lastDeletedId = fileId;
    backups.removeWhere((b) => b.id == fileId);
  }

  @override
  Future<int> pruneBackups({
    required int maxBackupsToKeep,
    bool allowInteractive = false,
  }) async {
    lastPrunedMaxKeep = maxBackupsToKeep;
    if (backups.length <= maxBackupsToKeep) return 0;
    final toDelete = backups.sublist(maxBackupsToKeep);
    backups = backups.sublist(0, maxBackupsToKeep);
    return toDelete.length;
  }
}

class FakeAuthBloc extends Fake implements AuthBloc {
  @override
  AuthState state;
  final StreamController<AuthState> _controller = StreamController<AuthState>.broadcast();
  AuthEvent? lastEvent;

  FakeAuthBloc({this.state = const Unauthenticated()});

  @override
  Stream<AuthState> get stream => _controller.stream;

  @override
  void add(AuthEvent event) {
    lastEvent = event;
    if (event is AuthSignInRequested) {
      state = const Authenticated(
        user: AuthUser(
          id: 'user-1',
          email: 'vidha.user@gmail.com',
          displayName: 'Vidha User',
        ),
      );
      _controller.add(state);
    } else if (event is AuthSignOutRequested) {
      state = const Unauthenticated();
      _controller.add(state);
    }
  }

  @override
  void emit(AuthState newState) {
    state = newState;
    _controller.add(state);
  }

  @override
  Future<void> close() async {
    await _controller.close();
  }
}



class FakeTemplatesBloc extends Fake implements TemplatesBloc {
  @override
  final TemplatesState state = const TemplatesState();
  @override
  Stream<TemplatesState> get stream => const Stream.empty();
}

class FakeLogsBloc extends Fake implements LogsBloc {
  @override
  final LogsState state = const LogsState();
  @override
  Stream<LogsState> get stream => const Stream.empty();
}

class FakeRepetitiveLogsBloc extends Fake implements RepetitiveLogsBloc {
  @override
  final RepetitiveLogsState state = const RepetitiveLogsState();
  @override
  Stream<RepetitiveLogsState> get stream => const Stream.empty();
}

class FakePreferencesBloc extends Fake implements PreferencesBloc {
  @override
  final PreferencesState state = const PreferencesState(isLoaded: true);
  @override
  Stream<PreferencesState> get stream => const Stream.empty();
}

class FakeCloudBackupBloc extends Fake implements CloudBackupBloc {
  @override
  CloudBackupState state;
  final StreamController<CloudBackupState> _controller = StreamController<CloudBackupState>.broadcast();
  CloudBackupEvent? lastEvent;

  FakeCloudBackupBloc({this.state = const CloudBackupInitial()});

  @override
  Stream<CloudBackupState> get stream => _controller.stream;

  @override
  void add(CloudBackupEvent event) {
    lastEvent = event;
  }

  @override
  Future<void> close() async {
    await _controller.close();
  }
}

class FakeSettingsBloc extends Fake implements SettingsBloc {
  SettingsEvent? lastAddedEvent;
  @override
  final SettingsState state;

  FakeSettingsBloc({this.state = const SettingsState()});

  @override
  Stream<SettingsState> get stream => const Stream.empty();

  @override
  void add(SettingsEvent event) {
    lastAddedEvent = event;
  }

  @override
  Future<void> close() async {}
}



void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File dbFile;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.testSharedPreferences = await SharedPreferences.getInstance();
    tempDir = Directory.systemTemp.createTempSync('drive_test_');
    dbFile = File('${tempDir.path}/vidha.sqlite');
    LocalBackupService.overrideDatabaseFile = dbFile;
  });

  tearDown(() {
    PreferencesService.testSharedPreferences = null;
    LocalBackupService.overrideDatabaseFile = null;
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('AuthUser & DriveBackupFile Models Unit Tests', () {
    test('AuthUser initials extraction handles multiple and single names', () {
      const userMulti = AuthUser(
        id: '1',
        email: 'john.doe@example.com',
        displayName: 'John Doe',
      );
      expect(userMulti.initials, 'JD');

      const userSingle = AuthUser(
        id: '2',
        email: 'alice@example.com',
        displayName: 'Alice',
      );
      expect(userSingle.initials, 'A');

      const userEmailOnly = AuthUser(
        id: '3',
        email: 'support@vidha.app',
      );
      expect(userEmailOnly.initials, 'S');
    });

    test('DriveBackupFile size formatting works across byte scales', () {
      final small = DriveBackupFile(
        id: '1',
        name: 'b1.sqlite',
        sizeBytes: 850,
        createdAt: DateTime.now(),
      );
      expect(small.formattedSize, '850 B');

      final medium = DriveBackupFile(
        id: '2',
        name: 'b2.sqlite',
        sizeBytes: 450 * 1024,
        createdAt: DateTime.now(),
      );
      expect(medium.formattedSize, '450.0 KB');

      final large = DriveBackupFile(
        id: '3',
        name: 'b3.sqlite',
        sizeBytes: (3.25 * 1024 * 1024).toInt(),
        createdAt: DateTime.now(),
      );
      expect(large.formattedSize, '3.3 MB');
    });

    test('DriveBackupFile formattedDate handles Today, Yesterday, and past dates', () {
      final now = DateTime.now();
      final todayFile = DriveBackupFile(
        id: '1',
        name: 'today.sqlite',
        sizeBytes: 1000,
        createdAt: now,
      );
      expect(todayFile.formattedDate, startsWith('Today at'));

      final yesterdayFile = DriveBackupFile(
        id: '2',
        name: 'yesterday.sqlite',
        sizeBytes: 1000,
        createdAt: now.subtract(const Duration(days: 1)),
      );
      expect(yesterdayFile.formattedDate, startsWith('Yesterday at'));

      final pastFile = DriveBackupFile(
        id: '3',
        name: 'past.sqlite',
        sizeBytes: 1000,
        createdAt: DateTime(2025, 6, 15, 14, 30),
      );
      expect(pastFile.formattedDate, '2025-06-15 2:30 PM');
    });

    test('DriveBackupFile entitySummary builds concise badge', () {
      final fileWithBoth = DriveBackupFile(
        id: '1',
        name: 'b.sqlite',
        sizeBytes: 1000,
        createdAt: DateTime.now(),
        categoryCount: 6,
        logCount: 142,
      );
      expect(fileWithBoth.entitySummary, '6 categories • 142 logs');

      final fileEmpty = DriveBackupFile(
        id: '2',
        name: 'b.sqlite',
        sizeBytes: 1000,
        createdAt: DateTime.now(),
      );
      expect(fileEmpty.entitySummary, 'Snapshot');
    });

    test('CloudBackupState fallback getters never throw TypeError when null values are supplied', () {
      const stateWithNulls = CloudBackupLoaded(
        backups: [],
        autoBackupEnabled: null,
        autoBackupFrequencyDays: null,
        maxCloudBackups: null,
      );
      expect(stateWithNulls.autoBackupEnabled, isTrue);
      expect(stateWithNulls.autoBackupFrequencyDays, equals(7));
      expect(stateWithNulls.maxCloudBackups, equals(5));

      const loadingWithNulls = CloudBackupLoading(
        operation: 'Test',
        autoBackupEnabled: null,
        autoBackupFrequencyDays: null,
        maxCloudBackups: null,
      );
      expect(loadingWithNulls.autoBackupEnabled, isTrue);
      expect(loadingWithNulls.autoBackupFrequencyDays, equals(7));
      expect(loadingWithNulls.maxCloudBackups, equals(5));
    });
  });

  group('AuthBloc Unit Tests', () {
    test('Emits Authenticated when checkCurrentUser finds an existing session', () async {
      final fakeAuthService = FakeAuthService(
        simulatedUser: const AuthUser(
          id: 'test-1',
          email: 'test@vidha.app',
          displayName: 'Test User',
        ),
      );

      final authBloc = AuthBloc(authService: fakeAuthService);
      expect(authBloc.state, const AuthInitial());

      final states = <AuthState>[];
      final sub = authBloc.stream.listen(states.add);

      authBloc.add(const AuthCheckRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.length, 1);
      expect(states[0], isA<Authenticated>());
      final auth = states[0] as Authenticated;
      expect(auth.user.email, 'test@vidha.app');

      await sub.cancel();
      await authBloc.close();
    });

    test('Emits Unauthenticated when checkCurrentUser has no session', () async {
      final fakeAuthService = FakeAuthService(simulatedUser: null);
      final authBloc = AuthBloc(authService: fakeAuthService);

      final states = <AuthState>[];
      final sub = authBloc.stream.listen(states.add);

      authBloc.add(const AuthCheckRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, const Unauthenticated());

      await sub.cancel();
      await authBloc.close();
    });

    test('Sign in success and sign out flow', () async {
      final fakeAuthService = FakeAuthService();
      final authBloc = AuthBloc(authService: fakeAuthService);

      final states = <AuthState>[];
      final sub = authBloc.stream.listen(states.add);

      authBloc.add(const AuthSignInRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<Authenticated>());

      authBloc.add(const AuthSignOutRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, const Unauthenticated());

      await sub.cancel();
      await authBloc.close();
    });
  });

  group('CloudBackupBloc Unit Tests', () {
    test('LoadCloudBackupsRequested queries drive service and emits CloudBackupLoaded', () async {
      final testBackup = DriveBackupFile(
        id: 'drive-1',
        name: 'vidha_backup_20261117.sqlite',
        sizeBytes: 245000,
        createdAt: DateTime.now(),
        categoryCount: 4,
        logCount: 50,
      );
      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [testBackup]);
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: FakeAppDatabase(),
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const LoadCloudBackupsRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.length, 2);
      expect(states[0], isA<CloudBackupLoading>());
      expect(states[1], isA<CloudBackupLoaded>());
      final loaded = states[1] as CloudBackupLoaded;
      expect(loaded.backups.length, 1);
      expect(loaded.backups.first.id, 'drive-1');

      await sub.cancel();
      await cloudBloc.close();
    });

    test('UploadCloudBackupRequested uploads and adds new snapshot to loaded list', () async {
      final fakeDrive = FakeGoogleDriveBackupService();
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: FakeAppDatabase(),
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const UploadCloudBackupRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<CloudBackupLoaded>());
      final loaded = states.last as CloudBackupLoaded;
      expect(loaded.backups.length, 1);
      expect(loaded.successMessage, 'Backup uploaded to cloud');

      await sub.cancel();
      await cloudBloc.close();
    });

    test('RestoreCloudBackupRequested restores database safely', () async {
      final testBackup = DriveBackupFile(
        id: 'drive-restore-1',
        name: 'vidha_backup_20261117.sqlite',
        sizeBytes: 150000,
        createdAt: DateTime.now(),
        categoryCount: 5,
        logCount: 88,
      );
      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [testBackup]);
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: FakeAppDatabase(),
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(RestoreCloudBackupRequested(backup: testBackup));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<CloudBackupLoaded>());
      final loaded = states.last as CloudBackupLoaded;
      expect(loaded.restoreResult?.isSuccess, true);
      expect(loaded.successMessage, 'Backup restored');

      await sub.cancel();
      await cloudBloc.close();
    });

    test('DeleteCloudBackupRequested removes backup from Drive', () async {
      final testBackup = DriveBackupFile(
        id: 'drive-to-delete',
        name: 'vidha_backup_old.sqlite',
        sizeBytes: 100000,
        createdAt: DateTime.now(),
      );
      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [testBackup]);
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: FakeAppDatabase(),
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const DeleteCloudBackupRequested(fileId: 'drive-to-delete'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(fakeDrive.lastDeletedId, 'drive-to-delete');
      expect(states.last, isA<CloudBackupLoaded>());
      final loaded = states.last as CloudBackupLoaded;
      expect(loaded.backups.isEmpty, true);

      await sub.cancel();
      await cloudBloc.close();
    });

    test('UpdateAutoBackupSettingsRequested updates frequency X and retention limit Y, and prunes excess backups', () async {
      final b1 = DriveBackupFile(id: 'b1', name: 'b1.sqlite', sizeBytes: 100, createdAt: DateTime.now());
      final b2 = DriveBackupFile(id: 'b2', name: 'b2.sqlite', sizeBytes: 100, createdAt: DateTime.now());
      final b3 = DriveBackupFile(id: 'b3', name: 'b3.sqlite', sizeBytes: 100, createdAt: DateTime.now());
      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [b1, b2, b3]);
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: FakeAppDatabase(),
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const UpdateAutoBackupSettingsRequested(
        enabled: true,
        frequencyDays: 3,
        maxBackups: 2,
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<CloudBackupLoaded>());
      final loaded = states.last as CloudBackupLoaded;
      expect(loaded.autoBackupEnabled, true);
      expect(loaded.autoBackupFrequencyDays, 3);
      expect(loaded.maxCloudBackups, 2);
      expect(loaded.backups.length, 2);
      expect(fakeDrive.lastPrunedMaxKeep, 2);

      await sub.cancel();
      await cloudBloc.close();
    });

    test('CheckAutoRestoreAfterLoginRequested automatically restores latest cloud backup when local database is empty', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final b1 = DriveBackupFile(
        id: 'latest-backup-id',
        name: 'vidha_backup_latest.sqlite',
        sizeBytes: 200,
        createdAt: DateTime.now(),
        categoryCount: 3,
        logCount: 15,
      );
      final b2 = DriveBackupFile(
        id: 'old-backup-id',
        name: 'vidha_backup_old.sqlite',
        sizeBytes: 150,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      );
      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [b1, b2]);
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: db,
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const CheckAutoRestoreAfterLoginRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(fakeDrive.lastRestoredId, 'latest-backup-id');
      expect(states.last, isA<CloudBackupLoaded>());
      final loaded = states.last as CloudBackupLoaded;
      expect(loaded.successMessage, 'Restored from cloud backup');
      expect(loaded.restoreResult?.isSuccess, true);

      await sub.cancel();
      await cloudBloc.close();
      await db.close();
    });

    test('CheckAutoRestoreAfterLoginRequested does NOT auto-restore when local database has existing records', () async {
      await PreferencesService.setLastAutoBackupTime(DateTime.now());
      final db = AppDatabase(NativeDatabase.memory());
      await db.into(db.templates).insert(
        TemplatesCompanion.insert(name: 'Existing Habit'),
      );
      await db.into(db.logs).insert(
        LogsCompanion.insert(
          templateId: 'Existing Habit',
          logTime: DateTime.now(),
        ),
      );

      final b1 = DriveBackupFile(
        id: 'cloud-backup-id',
        name: 'vidha_backup.sqlite',
        sizeBytes: 200,
        createdAt: DateTime.now(),
      );
      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [b1]);
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: db,
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const CheckAutoRestoreAfterLoginRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(fakeDrive.lastRestoredId, isNull);
      expect(fakeDrive.listBackupsCallCount, 0);
      expect(
        states.any((s) => s is CloudBackupLoaded && s.successMessage == 'Restored from cloud backup'),
        isFalse,
      );
      final initialLoaded = states.first as CloudBackupLoaded;
      expect(initialLoaded.successMessage, isNull);
      expect(initialLoaded.backups, isEmpty);

      await sub.cancel();
      await cloudBloc.close();
      await db.close();
    });

    test('CheckAutoBackupRequested uploads backup and prunes excess when scheduled interval elapsed', () async {
      await PreferencesService.setAutoBackupEnabled(true);
      await PreferencesService.setAutoBackupFrequencyDays(7);
      await PreferencesService.setMaxCloudBackups(3);
      await PreferencesService.setLastAutoBackupTime(
        DateTime.now().subtract(const Duration(days: 10)),
      );

      final b1 = DriveBackupFile(id: 'b1', name: 'b1.sqlite', sizeBytes: 100, createdAt: DateTime.now());
      final b2 = DriveBackupFile(id: 'b2', name: 'b2.sqlite', sizeBytes: 100, createdAt: DateTime.now());
      final b3 = DriveBackupFile(id: 'b3', name: 'b3.sqlite', sizeBytes: 100, createdAt: DateTime.now());

      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [b1, b2, b3]);
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: FakeAppDatabase(),
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const CheckAutoBackupRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<CloudBackupLoaded>());
      final loaded = states.last as CloudBackupLoaded;
      expect(loaded.successMessage, 'Cloud backup synced');
      expect(fakeDrive.lastPrunedMaxKeep, 3);
      expect(loaded.backups.length, 3);

      await sub.cancel();
      await cloudBloc.close();
    });
  });

  group('CloudSyncSettingsScreen Widget Tests', () {
    testWidgets('Renders Signed-Out State with Google Sign-In prompt', (tester) async {
      final fakeAuthBloc = FakeAuthBloc(state: const Unauthenticated());
      final fakeCloudBloc = FakeCloudBackupBloc(state: const CloudBackupInitial());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
            ],
            child: const CloudSyncSettingsScreen(),
          ),
        ),
      );

      expect(find.text('Cloud & Account'), findsOneWidget);
      expect(find.text('Google Drive Sync'), findsOneWidget);
      expect(find.text('Not Connected'), findsOneWidget);
      expect(find.text('Private & Isolated'), findsOneWidget);
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.text('Cloud Backups Locked'), findsOneWidget);

      // Tap Google Sign-In
      await tester.tap(find.byKey(const Key('google_signin_button')));
      await tester.pump();

      expect(fakeAuthBloc.lastEvent, isA<AuthSignInRequested>());
    });

    testWidgets('Renders Signed-In State with profile details and backup list', (tester) async {
      const user = AuthUser(
        id: 'usr-42',
        email: 'alex.rivera@gmail.com',
        displayName: 'Alex Rivera',
      );
      final fakeAuthBloc = FakeAuthBloc(state: const Authenticated(user: user));

      final testBackup = DriveBackupFile(
        id: 'drive-item-1',
        name: 'vidha_backup_20261117.sqlite',
        sizeBytes: 320 * 1024,
        createdAt: DateTime.now(),
        categoryCount: 6,
        logCount: 142,
      );

      final fakeCloudBloc = FakeCloudBackupBloc(
        state: CloudBackupLoaded(
          backups: [testBackup],
          lastBackupTime: testBackup.createdAt,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
            ],
            child: const CloudSyncSettingsScreen(),
          ),
        ),
      );

      // Verify profile card
      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('alex.rivera@gmail.com'), findsOneWidget);
      expect(find.text('AR'), findsOneWidget); // Fallback initials
      expect(find.text('Connected to Google Drive'), findsOneWidget);

      // Verify Cloud Backup operations
      expect(find.text('Drive AppData Backup'), findsOneWidget);
      expect(find.text('Backup to Google Drive Now'), findsOneWidget);
      expect(find.text('Available Cloud Backups'), findsOneWidget);
      expect(find.text('1'), findsOneWidget); // Count chip

      // Verify Cloud Backup item
      expect(find.text('320.0 KB • 6 categories • 142 logs'), findsOneWidget);
      expect(find.byIcon(Icons.restore_rounded), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    });

    testWidgets('Tapping restore opens confirmation modal with snapshot details', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const user = AuthUser(
        id: 'usr-42',
        email: 'alex.rivera@gmail.com',
        displayName: 'Alex Rivera',
      );
      final fakeAuthBloc = FakeAuthBloc(state: const Authenticated(user: user));

      final testBackup = DriveBackupFile(
        id: 'drive-item-1',
        name: 'vidha_backup_20261117.sqlite',
        sizeBytes: 320 * 1024,
        createdAt: DateTime.now(),
        categoryCount: 6,
        logCount: 142,
      );

      final fakeCloudBloc = FakeCloudBackupBloc(
        state: CloudBackupLoaded(
          backups: [testBackup],
          lastBackupTime: testBackup.createdAt,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
            ],
            child: const CloudSyncSettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap restore icon
      await tester.tap(find.byIcon(Icons.restore_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Restore Cloud Backup?'), findsOneWidget);
      expect(find.text('Snapshot Contents:'), findsOneWidget);
      expect(find.text('Restore Now'), findsOneWidget);

      // Tap Restore Now
      await tester.tap(find.text('Restore Now'));
      await tester.pump();

      expect(fakeCloudBloc.lastEvent, isA<RestoreCloudBackupRequested>());
      final event = fakeCloudBloc.lastEvent as RestoreCloudBackupRequested;
      expect(event.backup.id, 'drive-item-1');
    });

    testWidgets('Zero UI right overflow on compact 300px width', (tester) async {
      tester.view.physicalSize = const Size(300, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const user = AuthUser(
        id: 'usr-99',
        email: 'very.long.email.address.that.might.overflow@example.com',
        displayName: 'Alexander Maximilian von Hohenzollern',
      );
      final fakeAuthBloc = FakeAuthBloc(state: const Authenticated(user: user));

      final testBackup = DriveBackupFile(
        id: 'drive-item-compact',
        name: 'vidha_backup_20261117.sqlite',
        sizeBytes: 512 * 1024,
        createdAt: DateTime.now(),
        categoryCount: 12,
        logCount: 850,
      );

      final fakeCloudBloc = FakeCloudBackupBloc(
        state: CloudBackupLoaded(
          backups: [testBackup],
          lastBackupTime: testBackup.createdAt,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
            ],
            child: const CloudSyncSettingsScreen(),
          ),
        ),
      );

      // Expect no RenderFlex overflow exceptions
      expect(tester.takeException(), isNull);
    });

    testWidgets('Renders Auto Backup settings card and toggling switch dispatches UpdateAutoBackupSettingsRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const user = AuthUser(
        id: 'usr-42',
        email: 'alex.rivera@gmail.com',
        displayName: 'Alex Rivera',
      );
      final fakeAuthBloc = FakeAuthBloc(state: const Authenticated(user: user));
      final fakeCloudBloc = FakeCloudBackupBloc(
        state: const CloudBackupLoaded(
          backups: [],
          autoBackupEnabled: true,
          autoBackupFrequencyDays: 7,
          maxCloudBackups: 5,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
            ],
            child: const CloudSyncSettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Auto Backup & Retention'), findsOneWidget);
      expect(find.text('Automatic Cloud Backup'), findsOneWidget);
      expect(find.text('Backup Frequency'), findsOneWidget);
      expect(find.text('Max Backups to Retain'), findsOneWidget);

      // Tap switch to disable
      await tester.tap(find.byKey(const Key('auto_backup_switch_tile')));
      await tester.pump();

      expect(fakeCloudBloc.lastEvent, isA<UpdateAutoBackupSettingsRequested>());
      final event = fakeCloudBloc.lastEvent as UpdateAutoBackupSettingsRequested;
      expect(event.enabled, false);
    });

    testWidgets('Renders "Backs up everyday, retaining max Y" when frequency is 1 day', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const user = AuthUser(
        id: 'usr-42',
        email: 'alex.rivera@gmail.com',
        displayName: 'Alex Rivera',
      );
      final fakeAuthBloc = FakeAuthBloc(state: const Authenticated(user: user));
      final fakeCloudBloc = FakeCloudBackupBloc(
        state: const CloudBackupLoaded(
          backups: [],
          autoBackupEnabled: true,
          autoBackupFrequencyDays: 1,
          maxCloudBackups: 5,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
            ],
            child: const CloudSyncSettingsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Backs up everyday, retaining max 5'), findsOneWidget);
    });

    test('CloudBackupBloc listens to AuthBloc and auto-restores latest backup when user signs in with no local data', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final b1 = DriveBackupFile(
        id: 'auto-restore-sign-in-id',
        name: 'vidha_backup_user.sqlite',
        sizeBytes: 500,
        createdAt: DateTime.now(),
        categoryCount: 2,
        logCount: 10,
      );
      final fakeDrive = FakeGoogleDriveBackupService(initialBackups: [b1]);
      final fakeAuthBloc = FakeAuthBloc(state: const Unauthenticated());

      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: db,
        authBloc: fakeAuthBloc,
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      // Now user signs in
      fakeAuthBloc.emit(const Authenticated(
        user: AuthUser(id: 'u1', email: 'test@example.com', displayName: 'User One'),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(fakeDrive.lastRestoredId, 'auto-restore-sign-in-id');
      expect(
        states.any((s) => s is CloudBackupLoaded && s.successMessage == 'Restored from cloud backup'),
        isTrue,
      );

      await sub.cancel();
      await cloudBloc.close();
      await db.close();
    });

    test('Export and import settings preserves all preferences, layouts, and category order', () async {
      SharedPreferences.setMockInitialValues({
        PreferencesService.keyThemeMode: 'light',
        PreferencesService.keyUseMaterialYou: false,
        PreferencesService.keyStartOfMonthDay: 15,
        PreferencesService.keySettingsCardOrder: ['about', 'data_storage', 'cloud_sync', 'appearance'],
      });
      final mockPrefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());

      // Export settings to db
      await LocalBackupService.exportSettingsToDatabase(db, prefsOverride: mockPrefs);

      // Mutate local settings
      await mockPrefs.setString(PreferencesService.keyThemeMode, 'dark');
      await mockPrefs.setBool(PreferencesService.keyUseMaterialYou, true);
      await mockPrefs.setInt(PreferencesService.keyStartOfMonthDay, 1);
      await mockPrefs.setStringList(PreferencesService.keySettingsCardOrder, ['appearance', 'cloud_sync']);

      // Restore settings from db
      await LocalBackupService.importSettingsFromDatabase(db, prefsOverride: mockPrefs);

      // Verify all settings reverted back to the backup's settings
      expect(mockPrefs.getString(PreferencesService.keyThemeMode), 'light');
      expect(mockPrefs.getBool(PreferencesService.keyUseMaterialYou), false);
      expect(mockPrefs.getInt(PreferencesService.keyStartOfMonthDay), 15);
      expect(mockPrefs.getStringList(PreferencesService.keySettingsCardOrder), ['about', 'data_storage', 'cloud_sync', 'appearance']);

      await db.close();
    });

    testWidgets('Tapping cloud sync button when not signed in triggers AuthSignInRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeAuthBloc = FakeAuthBloc(state: const Unauthenticated());
      final fakeCloudBloc = FakeCloudBackupBloc(state: const CloudBackupInitial());
      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();
      final fakeRepLogsBloc = FakeRepetitiveLogsBloc();
      final fakePrefBloc = FakePreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepLogsBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cloudSyncBtn = find.byKey(const Key('home_cloud_sync_button'));
      expect(cloudSyncBtn, findsOneWidget);

      await tester.tap(cloudSyncBtn);
      await tester.pump();

      expect(fakeAuthBloc.lastEvent, isA<AuthSignInRequested>());
    });

    testWidgets('Tapping cloud sync button when signed in triggers UploadCloudBackupRequested', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const user = AuthUser(id: 'u1', email: 'test@example.com', displayName: 'User One');
      final fakeAuthBloc = FakeAuthBloc(state: const Authenticated(user: user));
      final fakeCloudBloc = FakeCloudBackupBloc(state: const CloudBackupInitial());
      final fakeTemplatesBloc = FakeTemplatesBloc();
      final fakeLogsBloc = FakeLogsBloc();
      final fakeRepLogsBloc = FakeRepetitiveLogsBloc();
      final fakePrefBloc = FakePreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
              BlocProvider<TemplatesBloc>.value(value: fakeTemplatesBloc),
              BlocProvider<LogsBloc>.value(value: fakeLogsBloc),
              BlocProvider<RepetitiveLogsBloc>.value(value: fakeRepLogsBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefBloc),
            ],
            child: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cloudSyncBtn = find.byKey(const Key('home_cloud_sync_button'));
      expect(cloudSyncBtn, findsOneWidget);

      await tester.tap(cloudSyncBtn);
      await tester.pump();

      expect(fakeCloudBloc.lastEvent, isA<UploadCloudBackupRequested>());
    });

    testWidgets('Tapping Cloud & Account in SettingsScreen opens CloudSyncSettingsScreen without triggering sign-in', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeAuthBloc = FakeAuthBloc(state: const Unauthenticated());
      final fakeCloudBloc = FakeCloudBackupBloc(state: const CloudBackupInitial());
      final fakeSettingsBloc = FakeSettingsBloc();
      final fakePrefBloc = FakePreferencesBloc();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: fakeCloudBloc),
              BlocProvider<SettingsBloc>.value(value: fakeSettingsBloc),
              BlocProvider<PreferencesBloc>.value(value: fakePrefBloc),
            ],
            child: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cloudAccountCard = find.text('Cloud & Account');
      expect(cloudAccountCard, findsOneWidget);

      await tester.tap(cloudAccountCard);
      await tester.pumpAndSettle();

      expect(find.byType(CloudSyncSettingsScreen), findsOneWidget);
      expect(fakeAuthBloc.lastEvent, isNull);
    });
  });

  group('DriveTokenService & Background Auto-Backup Scheduler', () {
    test('exchangeServerAuthCode stores refresh token and returns access token', () async {
      final tokenStore = InMemorySecureTokenStore();
      final mockClient = MockClient((request) async {
        expect(request.url.path, endsWith('/exchangeDriveAuthCode'));
        expect(request.headers['Authorization'], 'Bearer fb-id-token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['serverAuthCode'], 'server-code-123');

        return http.Response(
          jsonEncode({
            'accessToken': 'access-abc',
            'refreshToken': 'refresh-xyz',
            'expiresIn': 3600,
          }),
          200,
        );
      });

      final service = DriveTokenService(
        tokenStore: tokenStore,
        httpClient: mockClient,
        functionsBaseUrl: 'https://us-central1-vidha-bc947.cloudfunctions.net',
      );

      final token = await service.exchangeServerAuthCode(
        firebaseIdToken: 'fb-id-token',
        serverAuthCode: 'server-code-123',
      );

      expect(token.accessToken, 'access-abc');
      expect(await service.hasRefreshToken(), isTrue);
      final cached = await service.getCachedAccessToken();
      expect(cached?.accessToken, 'access-abc');
    });

    test('getOrRefreshAccessToken refreshes via Cloud Function and clears tokens on 401 invalid_grant', () async {
      final tokenStore = InMemorySecureTokenStore();
      await tokenStore.write('drive_oauth_refresh_token_v1', 'stored-refresh-token');

      var returnInvalidGrant = false;
      final mockClient = MockClient((request) async {
        expect(request.url.path, endsWith('/refreshDriveAccessToken'));
        if (returnInvalidGrant) {
          return http.Response(
            jsonEncode({'error': 'invalid_grant', 'message': 'Token revoked'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({'accessToken': 'fresh-access-1', 'expiresIn': 3600}),
          200,
        );
      });

      final service = DriveTokenService(
        tokenStore: tokenStore,
        httpClient: mockClient,
        functionsBaseUrl: 'https://us-central1-vidha-bc947.cloudfunctions.net',
      );

      final refreshed = await service.getOrRefreshAccessToken(
        getFirebaseIdToken: () async => 'fb-id-token',
      );
      expect(refreshed.accessToken, 'fresh-access-1');

      // Expire cached token manually and simulate Google revocation
      await tokenStore.write(
        'drive_oauth_access_expiry_v1',
        DateTime.now().toUtc().subtract(const Duration(minutes: 5)).toIso8601String(),
      );
      returnInvalidGrant = true;

      await expectLater(
        () => service.getOrRefreshAccessToken(
          getFirebaseIdToken: () async => 'fb-id-token',
        ),
        throwsA(isA<DriveReauthRequiredException>()),
      );
      expect(await service.hasRefreshToken(), isFalse);
    });

    test('GoogleAuthService.checkCurrentUser restores cached user without invoking GoogleSignIn popup', () async {
      SharedPreferences.setMockInitialValues({
        'auth_persisted_user_v1': jsonEncode(
          const AuthUser(
            id: 'uid-99',
            email: 'persisted@vidha.app',
            displayName: 'Persisted User',
          ).toJson(),
        ),
      });

      final authService = GoogleAuthService(
        tokenService: DriveTokenService(tokenStore: InMemorySecureTokenStore()),
      );
      final user = await authService.checkCurrentUser();
      expect(user, isNotNull);
      expect(user!.email, 'persisted@vidha.app');
    });

    test('AutoBackupScheduler.isBackupDue checks elapsed interval accurately', () {
      final now = DateTime(2026, 11, 26, 12, 0);
      expect(
        AutoBackupScheduler.isBackupDue(lastBackupTime: null, frequencyDays: 7, now: now),
        isTrue,
      );
      expect(
        AutoBackupScheduler.isBackupDue(
          lastBackupTime: now.subtract(const Duration(days: 6, hours: 23)),
          frequencyDays: 7,
          now: now,
        ),
        isTrue,
      );
      expect(
        AutoBackupScheduler.isBackupDue(
          lastBackupTime: now.subtract(const Duration(days: 3)),
          frequencyDays: 7,
          now: now,
        ),
        isFalse,
      );

      // Hourly intervals (-3, -6, -12)
      expect(AutoBackupScheduler.formatFrequencyLabel(-3), 'Every 3 hours');
      expect(AutoBackupScheduler.formatFrequencyLabel(-6), 'Every 6 hours');
      expect(AutoBackupScheduler.formatFrequencyLabel(-12), 'Every 12 hours');
      expect(AutoBackupScheduler.formatFrequencyLabel(1), 'Every day');
      expect(AutoBackupScheduler.formatFrequencyLabel(7), 'Every 7 days');

      expect(
        AutoBackupScheduler.isBackupDue(
          lastBackupTime: now.subtract(const Duration(hours: 2)),
          frequencyDays: -3,
          now: now,
        ),
        isFalse,
      );
      expect(
        AutoBackupScheduler.isBackupDue(
          lastBackupTime: now.subtract(const Duration(hours: 2, minutes: 50)),
          frequencyDays: -3,
          now: now,
        ),
        isTrue,
      );
      expect(
        AutoBackupScheduler.isBackupDue(
          lastBackupTime: now.subtract(const Duration(hours: 6)),
          frequencyDays: -6,
          now: now,
        ),
        isTrue,
      );
      expect(
        AutoBackupScheduler.isBackupDue(
          lastBackupTime: now.subtract(const Duration(hours: 11)),
          frequencyDays: -12,
          now: now,
        ),
        isFalse,
      );
      expect(
        AutoBackupScheduler.isBackupDue(
          lastBackupTime: now.subtract(const Duration(hours: 12)),
          frequencyDays: -12,
          now: now,
        ),
        isTrue,
      );
    });

    test('CloudBackupBloc sets needsDriveReauth without emitting error toast on silent startup check', () async {
      final db = AppDatabase(NativeDatabase.memory());

      final fakeDrive = FakeGoogleDriveBackupService()..shouldThrowReauthOnList = true;
      final cloudBloc = CloudBackupBloc(
        driveBackupService: fakeDrive,
        database: db,
      );

      final states = <CloudBackupState>[];
      final sub = cloudBloc.stream.listen(states.add);

      cloudBloc.add(const CheckAutoRestoreAfterLoginRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(states.last, isA<CloudBackupLoaded>());
      expect(states.last.needsDriveReauth, isTrue);

      await sub.cancel();
      await cloudBloc.close();
      await db.close();
    });

    test('PreferencesService.shouldShowSignInPrompt enforces 7-day cooldown', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 11, 27, 12, 0);

      expect(await PreferencesService.shouldShowSignInPrompt(now: now), isTrue);

      await PreferencesService.setLastSignInPromptTime(now);
      expect(
        await PreferencesService.shouldShowSignInPrompt(
          now: now.add(const Duration(days: 6)),
        ),
        isFalse,
      );
      expect(
        await PreferencesService.shouldShowSignInPrompt(
          now: now.add(const Duration(days: 7)),
        ),
        isTrue,
      );
    });

    test('PreferencesService.shouldShowNotificationPrompt enforces 7-day cooldown', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 11, 27, 12, 0);

      expect(await PreferencesService.shouldShowNotificationPrompt(now: now), isTrue);

      await PreferencesService.setLastNotificationPromptTime(now);
      expect(
        await PreferencesService.shouldShowNotificationPrompt(
          now: now.add(const Duration(days: 6)),
        ),
        isFalse,
      );
      expect(
        await PreferencesService.shouldShowNotificationPrompt(
          now: now.add(const Duration(days: 7)),
        ),
        isTrue,
      );
    });

    testWidgets('HomeScreen shows sign-in prompt on first launch when unauthenticated and respects 7-day cooldown on dismiss', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 11, 27, 12, 0);
      final fakeAuthBloc = FakeAuthBloc(state: const Unauthenticated());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: FakeCloudBackupBloc()),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc()),
              BlocProvider<LogsBloc>.value(value: FakeLogsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
              BlocProvider<PreferencesBloc>.value(value: FakePreferencesBloc()),
            ],
            child: HomeScreen(
              testTime: now,
              enableSignInPromptOverride: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Back up your ledger to Google Drive'), findsOneWidget);
      expect(find.byKey(const Key('signin_prompt_continue_button')), findsOneWidget);
      expect(find.byKey(const Key('signin_prompt_later_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('signin_prompt_later_button')));
      await tester.pumpAndSettle();

      expect(find.text('Back up your ledger to Google Drive'), findsNothing);
      expect(fakeAuthBloc.lastEvent, isNull);
      expect(
        await PreferencesService.shouldShowSignInPrompt(
          now: now.add(const Duration(days: 3)),
        ),
        isFalse,
      );
    });

    testWidgets('HomeScreen sign-in prompt Continue button dispatches AuthSignInRequested', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final fakeAuthBloc = FakeAuthBloc(state: const Unauthenticated());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AuthBloc>.value(value: fakeAuthBloc),
              BlocProvider<CloudBackupBloc>.value(value: FakeCloudBackupBloc()),
              BlocProvider<TemplatesBloc>.value(value: FakeTemplatesBloc()),
              BlocProvider<LogsBloc>.value(value: FakeLogsBloc()),
              BlocProvider<RepetitiveLogsBloc>.value(value: FakeRepetitiveLogsBloc()),
              BlocProvider<PreferencesBloc>.value(value: FakePreferencesBloc()),
            ],
            child: const HomeScreen(
              enableSignInPromptOverride: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('signin_prompt_continue_button')));
      await tester.pumpAndSettle();

      expect(fakeAuthBloc.lastEvent, isA<AuthSignInRequested>());
    });
  });
}

class FakeAppDatabase extends Fake implements AppDatabase {}
