# Sportiva – Training Coach

App multipiattaforma (Android smartphone/tablet, Android TV / Google TV, Windows, Web) per allenamenti sportivi guidati, con il calcio come sport principale.

Versione: **MVP 0.1** · Flutter 3.50 · Dart 3.14

![Dashboard](docs/screenshots/pc_dashboard.png)

---

## 1. Come avviare l'app

### Requisiti
- [Flutter](https://docs.flutter.dev/get-started/install) 3.50 o superiore (`flutter --version`)
- Android: Android Studio con Android SDK (per smartphone, tablet e TV)
- Windows: Visual Studio 2022 con il carico di lavoro "Sviluppo di applicazioni desktop con C++"
- Web: Google Chrome

### Primo avvio
```bash
cd sportiva
flutter pub get
flutter run -d chrome        # browser
flutter run -d windows       # PC Windows (da un PC Windows)
flutter run                  # smartphone / tablet / TV Android collegato o emulatore
```

Al primo avvio crea un profilo: **il primo account creato sul dispositivo è l'amministratore** (modalità locale).

### Provare l'interfaccia TV su PC o browser
```bash
flutter run -d chrome --dart-define=FORCE_TV=true
```
Su un vero Android TV la modalità TV si attiva da sola. Si naviga con le frecce del telecomando e il tasto OK.

### Compilare le versioni da distribuire
```bash
flutter build apk --release                # Android (smartphone, tablet, TV)
flutter build appbundle --release          # Google Play
flutter build windows --release            # Windows
flutter build web --release --no-web-resources-cdn   # Web, funziona anche senza CDN
```

### Test automatici
```bash
flutter analyze
flutter test
```

---

## 2. Supabase (facoltativo): login online e sincronizzazione

Senza configurazione l'app funziona **in modalità locale**: account, esercizi e allenamenti restano sul dispositivo e tutto funziona offline.

Per attivare account online, sincronizzazione e contenuti condivisi:

1. Crea un progetto su [supabase.com](https://supabase.com).
2. In **SQL Editor** esegui il file [`supabase/schema.sql`](supabase/schema.sql): crea le tabelle, le regole di sicurezza (RLS), il bucket `exercise-media` e il trigger dei profili.
3. In **Project Settings → API** copia *Project URL* e la chiave pubblica (*anon* / *publishable*). **Non usare mai la chiave `service_role` nell'app.**
4. Copia `config/supabase.example.json` in `config/supabase.json` e inserisci i valori (il file è escluso da git).
5. Avvia con:
   ```bash
   flutter run --dart-define-from-file=config/supabase.json
   ```
6. Registrati nell'app, poi rendi admin il tuo account (in SQL Editor):
   ```sql
   update public.user_profiles set role = 'admin'
     where user_id = (select id from auth.users where email = 'tua@email.it');
   ```
7. Nel pannello amministratore premi **"Pubblica tutto"** per caricare sul server gli esercizi iniziali.

Le credenziali non vanno mai scritte nel codice né condivise in chat.

---

## 3. Architettura

```
lib/
├── main.dart                 Avvio: DB locale, dati iniziali, Supabase, rilevamento TV
├── app/                      App, rotte (go_router), provider (Riverpod)
├── core/                     Tema, colori, layout adattivo, componenti riutilizzabili
├── data/                     MODULO DATABASE
│   ├── models/               12 entità (Sport, Exercise, WorkoutSession, …)
│   ├── local/                Database locale offline (sembast: file su Android/Windows, IndexedDB sul web)
│   ├── seed/                 Contenuti iniziali (calcio + altri sport, programmi)
│   ├── repositories/         Accesso ai dati (contenuti, allenamenti, utenti)
│   ├── remote/               Supabase (auth, tabelle, storage)
│   └── sync/                 Sincronizzazione offline-first
└── features/                 Un modulo per funzionalità
    ├── auth/                 Accesso, registrazione, ruoli
    ├── dashboard/            Schermata principale
    ├── sports/               Sport e categorie
    ├── exercises/            Elenco esercizi per categoria
    ├── exercise_details/     Scheda esercizio
    ├── workout/              Allenamento guidato (motore + schermata)
    ├── automatic_counter/    Conteggio automatico (fotocamera + riconoscimento movimenti)
    ├── programs/             Programmi di allenamento
    ├── statistics/           Statistiche, grafici, calendario
    ├── profile/              Profilo, obiettivi, privacy
    ├── admin/                Pannello amministratore
    ├── video_player/         Lettore video
    └── shell/                Navigazione adattiva (barra inferiore / menu laterale / TV)
```

### Scelte tecniche (versioni verificate e compatibili con Flutter 3.50)
| Ambito | Libreria | Note |
|---|---|---|
| Stato | flutter_riverpod 3.5 | provider reattivi sul database locale |
| Navigazione | go_router 18 | rotte reali, link diretti, protezione admin |
| Database locale | sembast 3.10 / sembast_web 2.4 | funziona su Android, Windows e Web |
| Backend | supabase_flutter 2.18 | facoltativo, attivato via `--dart-define` |
| Video | video_player 2.14 + video_player_win 3.3 | Android, Web e Windows |
| Grafici | fl_chart 1.3 | |
| Fotocamera | camera 0.12 + google_mlkit_pose_detection 1.0.3 | **solo Android** (ML Kit non supporta Web e Windows) |
| Immagini admin | file_picker 13 | upload su Supabase Storage o salvataggio locale |
| Font | Inter (incluso, licenza OFL) | nessun download a runtime |

### Layout adattivo
- **Smartphone** (< 600 px): barra di navigazione inferiore.
- **Tablet** (600–1100 px): menu laterale compatto.
- **PC** (≥ 1100 px): barra laterale completa e dashboard a due colonne con statistiche.
- **Android TV**: rilevata dal sistema (`UiModeManager`), menu grande, focus lime ben visibile, navigazione con telecomando, margini per l'overscan.

### Allenamento guidato
`features/workout/domain/workout_engine.dart` è una macchina a stati pura (testata): *preparati → serie → recupero → serie successiva → esercizio successivo → fine*. Gestisce pausa, ripresa, salta, ripeti, termina, recupero +15 s e correzione del conteggio.

### Conteggio automatico
Tre modalità selezionabili durante l'esercizio:
1. **Manuale**: pulsante grande "+1" e correzione "−1" (sempre disponibile).
2. **Timer**: tempo di lavoro e recupero automatici.
3. **Fotocamera** (Android): ML Kit Pose Detection riconosce 33 punti del corpo **sul dispositivo**. Movimenti supportati: squat, salti, jumping jack, affondi, piegamenti.

Il rilevatore conta una ripetizione solo quando riconosce il movimento completo con punti affidabili. Se il corpo non è visibile mostra lo stato ("Nessuna persona rilevata", "Posizionati in modo che si veda tutto il corpo") e **non conta nulla**. Tocchi di palla, passaggi e tiri non sono riconoscibili in modo affidabile con la sola posa del corpo, quindi per quegli esercizi l'app usa il conteggio manuale e lo dice chiaramente.

### Sicurezza e privacy
- Modalità locale: password protette con PBKDF2-HMAC-SHA256 e salt casuale.
- Supabase: autenticazione gestita dal server; regole RLS: ognuno vede solo i propri allenamenti, solo gli admin modificano i contenuti, nessun utente può assegnarsi il ruolo admin.
- Fotocamera: consenso esplicito prima dell'uso, elaborazione sul dispositivo, nessuna registrazione.
- Profili junior (sotto i 14 anni): consenso del genitore per fotocamera e sincronizzazione online.
- Dati dimostrativi sempre marcati "Demo", mai sincronizzati, eliminabili dal profilo.

---

## 4. Cosa è già funzionante
- Registrazione / accesso, sessione persistente, ruoli utente e admin
- Dashboard con saluto, "Inizia allenamento", "Continua il tuo allenamento", sport, programmi consigliati, progressi e ultimi allenamenti
- 5 sport: **Calcio** (11 categorie, 25 esercizi completi), Fitness (5), Basket, Atletica e Pallavolo (2 ciascuno)
- Scheda esercizio completa con video, parametri, indicazioni tecniche, errori, varianti e "INIZIA ESERCIZIO"
- Allenamento guidato con serie, ripetizioni, timer, recupero automatico, pausa/riprendi/termina e schermata finale
- 8 programmi pronti (6 di calcio + portiere + fitness) con salta, ripeti, pausa e termina; ripresa dei programmi interrotti
- Salvataggio automatico di sessioni e progressi per esercizio
- Profilo, obiettivo settimanale, privacy; statistiche con grafico settimanale, calendario e storico
- Pannello amministratore: sport, categorie, esercizi (con video e immagine), programmi con ordine e serie/ripetizioni modificabili
- Funzionamento offline completo; sincronizzazione con Supabase quando configurato

## 5. Cosa resta da sviluppare
- Video dimostrativi reali: ora ci sono **video di esempio con licenza libera** (segnaposto). Inseriscili dal pannello admin.
- Fotografie reali per le copertine (ora copertine grafiche generate, funzionanti offline).
- Prova del riconoscimento con fotocamera su dispositivi Android reali e taratura delle soglie.
- Download dei video per l'uso offline (solo se autorizzati).
- Sincronizzazione bidirezionale degli allenamenti tra più dispositivi (oggi: invio al server).
- Recupero password, gestione account genitore/figlio più completa.
- Contenuti completi per Basket, Atletica e Pallavolo.
- Notifiche e promemoria, suoni personalizzati, localizzazione in altre lingue.

---

## 6. Licenze dei contenuti
- Font Inter: SIL Open Font License (`assets/fonts/Inter-LICENSE.txt`).
- Video di esempio: dal repository pubblico di Flutter (`flutter.github.io/assets-for-api-docs`, licenza BSD). Sono solo segnaposto.
- Testi degli esercizi: scritti per questo progetto.
