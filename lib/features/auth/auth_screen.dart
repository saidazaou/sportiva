import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover_art.dart';
import '../../data/models/models.dart';
import 'auth_controller.dart';

/// Accesso e registrazione.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _register = true;
  bool _busy = false;
  String? _error;
  bool _obscure = true;

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _age = TextEditingController();
  String _sport = 'football';
  ExerciseLevel _level = ExerciseLevel.beginner;
  String _goal = trainingGoals.first;
  bool _parentConsent = false;

  int? get _ageValue => int.tryParse(_age.text.trim());
  bool get _isMinor => (_ageValue ?? 99) < UserProfile.minorAgeThreshold;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = ref.read(authProvider);
    try {
      if (_register) {
        await auth.register(
          RegistrationData(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            age: _ageValue,
            favoriteSportId: _sport,
            level: _level,
            goal: _goal,
            parentalConsent: _parentConsent,
          ),
        );
      } else {
        await auth.login(_email.text, _password.text);
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Errore imprevisto: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = ref.watch(authProvider).isOnlineMode;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = _buildForm(context, online);
    return Scaffold(
      body: wide
          ? Row(
              children: [
                Expanded(child: _Hero()),
                SizedBox(width: 520, child: form),
              ],
            )
          : form,
    );
  }

  Widget _buildForm(BuildContext context, bool online) {
    final t = Theme.of(context).textTheme;
    final sports = ref.watch(sportsProvider).value ?? const <Sport>[];
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _form,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SportivaLogo(size: 44, showTagline: true),
                    const SizedBox(height: 28),
                    Text(_register ? 'Crea il tuo profilo' : 'Bentornato!', style: t.headlineMedium),
                    const SizedBox(height: 6),
                    Text(
                      _register
                          ? 'Pochi dati per personalizzare i tuoi allenamenti.'
                          : 'Accedi per continuare ad allenarti.',
                      style: t.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    _ModeNotice(online: online),
                    const SizedBox(height: 20),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('Registrati')),
                        ButtonSegment(value: false, label: Text('Accedi')),
                      ],
                      selected: {_register},
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppColors.lime,
                        selectedForegroundColor: AppColors.onLime,
                      ),
                      onSelectionChanged: (s) => setState(() {
                        _register = s.first;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    if (_register) ...[
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.givenName],
                        decoration: const InputDecoration(labelText: 'Nome', prefixIcon: Icon(Icons.person_outline)),
                        validator: (v) => (v == null || v.trim().length < 2) ? 'Inserisci il tuo nome' : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                      validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()))
                          ? 'Email non valida'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText: _register ? 'Almeno 8 caratteri' : null,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Mostra password' : 'Nascondi password',
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: (v) => (v == null || (_register && v.length < 8) || v.isEmpty)
                          ? 'La password deve avere almeno 8 caratteri'
                          : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (_register) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _age,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Età',
                                prefixIcon: Icon(Icons.cake_outlined),
                              ),
                              onChanged: (_) => setState(() {}),
                              validator: (v) {
                                final a = int.tryParse(v ?? '');
                                if (a == null || a < 4 || a > 99) return 'Età non valida';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<ExerciseLevel>(
                              isExpanded: true,
                              initialValue: _level,
                              decoration: const InputDecoration(labelText: 'Livello'),
                              items: [
                                for (final l in ExerciseLevel.values) DropdownMenuItem(value: l, child: Text(l.label)),
                              ],
                              onChanged: (v) => setState(() => _level = v ?? _level),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _sport,
                        decoration: const InputDecoration(labelText: 'Sport preferito'),
                        items: [
                          for (final s in sports) DropdownMenuItem(value: s.id, child: Text(s.name)),
                          if (sports.isEmpty) const DropdownMenuItem(value: 'football', child: Text('Calcio')),
                        ],
                        onChanged: (v) => setState(() => _sport = v ?? _sport),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _goal,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Obiettivo'),
                        items: [for (final g in trainingGoals) DropdownMenuItem(value: g, child: Text(g))],
                        onChanged: (v) => setState(() => _goal = v ?? _goal),
                      ),
                      if (_isMinor && _age.text.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.child_care, color: AppColors.info),
                                  SizedBox(width: 8),
                                  Text('Profilo junior', style: TextStyle(fontWeight: FontWeight.w700)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Per i ragazzi sotto i 14 anni i dati restano sul dispositivo e la fotocamera '
                                'richiede il consenso di un genitore.',
                              ),
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _parentConsent,
                                onChanged: (v) => setState(() => _parentConsent = v ?? false),
                                controlAffinity: ListTileControlAffinity.leading,
                                title: const Text('Sono un genitore e autorizzo la creazione del profilo'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _busy || (_register && _isMinor && _age.text.isNotEmpty && !_parentConsent)
                          ? null
                          : _submit,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.onLime),
                            )
                          : Text(_register ? 'CREA PROFILO' : 'ACCEDI'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeNotice extends StatelessWidget {
  const _ModeNotice({required this.online});
  final bool online;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(online ? Icons.cloud_done_outlined : Icons.phone_android, color: AppColors.lime, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              online
                  ? 'Account online: i tuoi allenamenti vengono sincronizzati.'
                  : 'Modalità locale: l\'account e i dati restano su questo dispositivo. '
                        'Il primo profilo creato è l\'amministratore.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        const CoverArt(iconKey: 'soccer', iconSize: 220, seed: 3),
        Padding(
          padding: const EdgeInsets.all(56),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Allenati come\nun professionista.', style: t.displaySmall),
              const SizedBox(height: 12),
              Text(
                'Esercizi guidati, video dimostrativi e progressi\nsalvati automaticamente.',
                style: t.titleMedium?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
