import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:intl/date_symbol_data_local.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:sportiva/app/app.dart';
import 'package:sportiva/app/providers.dart';
import 'package:sportiva/data/local/local_database.dart';
import 'package:sportiva/data/seed/seeder.dart';
import 'package:sportiva/features/auth/auth_controller.dart';

void main() {
  testWidgets('avvio: schermata di registrazione, poi dashboard dopo il login locale', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    late ProviderContainer container;
    await tester.runAsync(() async {
      await initializeDateFormatting('it');
      final db = LocalDatabase(await newDatabaseFactoryMemory().openDatabase('smoke.db'));
      await Seeder(db).run();
      container = ProviderContainer(overrides: [localDatabaseProvider.overrideWithValue(db)]);
    });
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const SportivaApp()));
    await tester.pumpAndSettle();
    expect(find.text('Crea il tuo profilo'), findsOneWidget);

    await tester.runAsync(
      () => container
          .read(authProvider)
          .register(const RegistrationData(name: 'Said', email: 'test@example.com', password: 'password123', age: 20)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Said'), findsWidgets);
    expect(find.text('INIZIA ALLENAMENTO'), findsOneWidget);
    expect(container.read(authProvider).isAdmin, isTrue); // primo account locale = admin
  });
}
