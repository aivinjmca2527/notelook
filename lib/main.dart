import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database.dart';
import 'core/router.dart';
import 'core/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ponytail: Reverted lazy DB init. Isar.open() uses heavy FFI which blocks
  // the main isolate if done after runApp(), causing massive UI jank and lag.
  // It MUST be awaited before runApp() so it finishes while the native splash
  // screen is still showing, keeping the actual app UI 60fps.
  await initIsar();

  runApp(const ProviderScope(child: LocalArchiveApp()));
}

class LocalArchiveApp extends StatelessWidget {
  const LocalArchiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Local Archive',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
