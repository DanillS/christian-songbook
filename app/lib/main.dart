import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/db/app_database.dart';
import 'core/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SongbookBootstrap());
}

/// Opens the database before showing the app, but keeps the screen responsive
/// and turns startup failures into a readable message with a retry button
/// instead of a blank Flutter splash.
class SongbookBootstrap extends StatefulWidget {
  const SongbookBootstrap({super.key, this.openDatabase = AppDatabase.open});

  /// Overridable for tests.
  final Future<AppDatabase> Function() openDatabase;

  @override
  State<SongbookBootstrap> createState() => _SongbookBootstrapState();
}

class _SongbookBootstrapState extends State<SongbookBootstrap> {
  AppDatabase? _database;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _open();
  }

  /// Loads the database and attaches the error handler right away, so a
  /// failure is never reported as an unhandled async error (which would leave
  /// the user staring at a blank screen).
  void _open() {
    widget.openDatabase().then(
      (database) {
        if (!mounted) return;
        setState(() {
          _database = database;
          _error = null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _error = error;
        });
      },
    );
  }

  void _retry() {
    setState(() {
      _error = null;
    });
    _open();
  }

  @override
  Widget build(BuildContext context) {
    final database = _database;
    if (database != null) {
      return ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const SongbookApp(),
      );
    }
    if (_error != null) {
      return StartupError(error: '$_error', onRetry: _retry);
    }
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

/// Shown when the database cannot be opened (for example, the phone ran out of
/// free space while the seed was being copied).
class StartupError extends StatelessWidget {
  const StartupError({super.key, required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.storage_outlined, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Не удалось запустить приложение /\n'
                        'Could not start the app /\n'
                        '无法启动应用',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Проверьте свободное место на устройстве и повторите. /\n'
                        'Check the free storage space and try again. /\n'
                        '请检查设备上的可用存储空间，然后重试。',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      SelectableText(
                        error,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: onRetry,
                        child: const Text('Повторить / Retry / 重试'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
