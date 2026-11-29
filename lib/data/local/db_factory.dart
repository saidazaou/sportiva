// Sceglie il motore del database locale in base alla piattaforma:
// - Android / Windows: file su disco (sembast_io)
// - Web: IndexedDB del browser (sembast_web)
export 'db_factory_io.dart' if (dart.library.js_interop) 'db_factory_web.dart';
