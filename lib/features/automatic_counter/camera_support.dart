import 'package:flutter/foundation.dart';

/// Il riconoscimento dei movimenti usa Google ML Kit, disponibile solo su
/// Android (e iOS). Su Windows, Web e TV senza fotocamera si usa il
/// conteggio manuale o il timer.
bool get isCameraCountingSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
