import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';

class PinPage extends ConsumerStatefulWidget {
  const PinPage({super.key, required this.onUnlock, required this.biometrics});
  final VoidCallback onUnlock;
  final bool biometrics;
  @override
  ConsumerState<PinPage> createState() => _PinPageState();
}

class _PinPageState extends ConsumerState<PinPage> {
  final controller = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> unlock({bool biometric = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final security = ref.read(securityProvider);
      final ok = biometric
          ? await security.unlockBiometric()
          : await security.verify(controller.text);
      if (!mounted) return;
      if (ok) {
        widget.onUnlock();
      } else {
        setState(() {
          error = biometric
              ? 'Authentification annulée. Utilisez votre PIN.'
              : 'Ce PIN ne correspond pas. Réessayez.';
          controller.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message
              : 'Authentification indisponible. Utilisez votre PIN.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: BrandMark(size: 68)),
                const SizedBox(height: 35),
                const Text(
                  'Votre espace vous attend.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Saisissez votre PIN pour retrouver vos finances.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Palette.muted, height: 1.6),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: controller,
                  obscureText: true,
                  maxLength: 6,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  enabled: !busy,
                  style: const TextStyle(fontSize: 26, letterSpacing: 12),
                  onSubmitted: (_) => unlock(),
                  decoration: InputDecoration(
                    labelText: 'PIN à 6 chiffres',
                    counterText: '',
                    errorText: error,
                    errorMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: busy ? null : unlock,
                  child: Text(busy ? 'Vérification…' : 'Déverrouiller'),
                ),
                if (widget.biometrics) ...[
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => unlock(biometric: true),
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: const Text('Utiliser la biométrie'),
                  ),
                ],
                const SizedBox(height: 30),
                const Text(
                  '5 erreurs déclenchent une pause d’une minute. Sans votre PIN, le registre ne peut pas être déverrouillé par l’application.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: Palette.muted,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
