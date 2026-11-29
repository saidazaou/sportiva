import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'providers.dart';
import 'router.dart';

class SportivaApp extends ConsumerStatefulWidget {
  const SportivaApp({super.key});

  @override
  ConsumerState<SportivaApp> createState() => _SportivaAppState();
}

class _SportivaAppState extends ConsumerState<SportivaApp> {
  late final router = buildRouter(ref);

  @override
  Widget build(BuildContext context) {
    final isTv = ref.watch(isTvProvider);
    // Avvia la sincronizzazione (non fa nulla in modalità locale).
    ref.watch(syncServiceProvider);
    return MaterialApp.router(
      title: 'Sportiva – Training Coach',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(tv: isTv),
      darkTheme: AppTheme.dark(tv: isTv),
      themeMode: ThemeMode.dark,
      locale: const Locale('it'),
      supportedLocales: const [Locale('it'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    );
  }
}
