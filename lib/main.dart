import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart' show FlutterQuillLocalizations;
import 'core/theme/app_theme.dart';
import 'features/home/presentation/pages/main_layout_page.dart';
import 'features/notes/data/repositories/note_repository.dart';
import 'features/notes/domain/models/workspace_item.dart';
import 'features/notes/presentation/providers/note_provider.dart';
import 'core/theme/theme_provider.dart';
import 'features/flashcards/domain/models/flashcard.dart';
import 'features/dictionary/domain/models/dictionary_word.dart';

void main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Hive.initFlutter();
  Hive.registerAdapter(WorkspaceItemAdapter());
  Hive.registerAdapter(FlashcardAdapter());
  Hive.registerAdapter(DictionaryWordAdapter());
  
  await Hive.openBox<WorkspaceItem>('workspace');
  await Hive.openBox<String>('pdf_strokes');
  await Hive.openBox<String>('settings');
  await Hive.openBox<String>('note_versions');
  await Hive.openBox<Flashcard>('flashcards');
  await Hive.openBox<DictionaryWord>('dictionary');
  
  final repo = NoteRepository();
  await repo.init();
  
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    WindowOptions windowOptions = const WindowOptions(
      size: Size(1200, 800),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.maximize();
      await windowManager.focus();
      await windowManager.setPreventClose(true); // Prevent default close to show dialog
    });
  }

  runApp(
    ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MyApp()
    )
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    ThemeData getTheme(AppThemeMode mode) {
      switch (mode) {
        case AppThemeMode.light:
          return AppTheme.lightTheme;
        case AppThemeMode.dark:
          return AppTheme.darkTheme;
        case AppThemeMode.sepia:
          return AppTheme.sepiaTheme;
        case AppThemeMode.midnight:
          return AppTheme.midnightTheme;
        case AppThemeMode.pastel:
          return AppTheme.pastelTheme;
        case AppThemeMode.hacker:
          return AppTheme.hackerTheme;
      }
    }

    return MaterialApp(
      title: 'PDF Soru Çözüm',
      debugShowCheckedModeBanner: false,
      theme: getTheme(themeMode),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr', 'TR'),
        Locale('en', 'US'),
      ],
      home: const MainLayoutPage(),
    );
  }
}
