import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/layout/device_info.dart';
import 'data/local/local_database.dart';
import 'data/remote/supabase_service.dart';
import 'data/seed/seeder.dart';
import 'features/auth/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('it');

  // 1. Database locale + contenuti iniziali (funziona offline).
  final db = await LocalDatabase.open();
  await Seeder(db).run();

  // 2. Supabase solo se configurato con --dart-define.
  await SupabaseService.instance.init();

  // 3. Tipo di dispositivo (Android TV?).
  final device = await DeviceInfo.detect();

  final container = ProviderContainer(
    overrides: [localDatabaseProvider.overrideWithValue(db), deviceInfoProvider.overrideWithValue(device)],
  );
  // 4. Ripristina la sessione dell'utente.
  final AuthController auth = container.read(authProvider);
  await auth.restore();

  runApp(UncontrolledProviderScope(container: container, child: const SportivaApp()));
}
