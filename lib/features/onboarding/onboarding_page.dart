import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../data/models.dart';

const _slides = [
  (
    '01 / PRENDRE LE CONTRÔLE',
    'Votre argent.\nEnfin, une vue claire.',
    'Revenus, dépenses et petits plaisirs : suivez chaque mouvement, sans perdre le fil.',
    Icons.account_balance_wallet_outlined,
  ),
  (
    '02 / MIEUX SE COMPRENDRE',
    'Les habitudes se voient.\nLes progrès aussi.',
    'Découvrez ce qui compte dans vos dépenses grâce à des analyses locales et explicables.',
    Icons.insights_rounded,
  ),
  (
    '03 / VOIR PLUS LOIN',
    'Et si demain\ncommençait aujourd’hui ?',
    'Anticipez vos dépenses et testez vos projets avec le simulateur MoneyMind.',
    Icons.hub_outlined,
  ),
  (
    '04 / PASSER À L’ACTION',
    'Vos projets méritent\nun premier pas.',
    'Créez votre espace privé, réservez votre épargne et avancez à votre rythme.',
    Icons.flag_outlined,
  ),
];

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});
  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _pages = PageController();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _income = TextEditingController();
  final _pin = TextEditingController();
  final _pinAgain = TextEditingController();
  int _index = 0;
  bool _creating = false, _busy = false, _demo = false;
  String _currency = 'TND';
  String? _error;
  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _income.dispose();
    _pin.dispose();
    _pinAgain.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final profile = Profile(
        name: _name.text.trim(),
        income: _income.text.trim().isEmpty
            ? 0
            : Money.parse(_income.text, currency: _currency),
        currency: _currency,
        onboarded: true,
        demo: _demo,
      );
      await ref.read(repositoryProvider).db.transaction(() async {
        if (_demo) {
          await ref
              .read(repositoryProvider)
              .createDemo(profile, DateTime.now());
        } else {
          await ref.read(repositoryProvider).saveProfile(profile);
        }
        if (_pin.text.isNotEmpty) {
          await ref.read(securityProvider).setPin(_pin.text);
        }
      });
      await ref.read(ledgerProvider.notifier).reload();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is FormatException ? e.message : 'Création impossible. Vérifiez le stockage sécurisé de votre appareil et réessayez.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: _creating
                ? _profileForm()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          BrandMark(size: 36),
                          SizedBox(width: 12),
                          Text(
                            'MoneyMind',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: PageView.builder(
                          controller: _pages,
                          itemCount: _slides.length,
                          onPageChanged: (i) => setState(() => _index = i),
                          itemBuilder: (context, i) => SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 50),
                                Center(
                                  child: Container(
                                    width: 210,
                                    height: 210,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          Palette.purple.withValues(alpha: .32),
                                          Palette.purple.withValues(alpha: .04),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Palette.violet.withValues(
                                          alpha: .14,
                                        ),
                                      ),
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Container(
                                          width: 150,
                                          height: 150,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Palette.violet.withValues(
                                                alpha: .17,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Container(
                                          width: 94,
                                          height: 94,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              30,
                                            ),
                                            gradient: const LinearGradient(
                                              colors: [
                                                Palette.purple,
                                                Color(0xFFB395FA),
                                              ],
                                              begin: Alignment.bottomLeft,
                                              end: Alignment.topRight,
                                            ),
                                          ),
                                          child: Icon(
                                            _slides[i].$4,
                                            size: 46,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const Positioned(
                                          top: 15,
                                          right: 20,
                                          child: Icon(
                                            Icons.auto_awesome_rounded,
                                            color: Palette.violet,
                                            size: 22,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 45),
                                Eyebrow(_slides[i].$1, color: Palette.violet),
                                const SizedBox(height: 20),
                                Text(
                                  _slides[i].$2,
                                  style: const TextStyle(
                                    fontSize: 34,
                                    height: 1.2,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  _slides[i].$3,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Palette.muted,
                                    height: 1.8,
                                  ),
                                ),
                                const SizedBox(height: 28),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          4,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.all(4),
                            width: i == _index ? 24 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? Palette.violet
                                  : Palette.muted.withValues(alpha: .3),
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () {
                          if (_index == 3) {
                            setState(() => _creating = true);
                          } else {
                            _pages.nextPage(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                            );
                          }
                        },
                        child: Text(
                          _index == 3 ? 'Créer mon espace' : 'Continuer  →',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => setState(() => _creating = true),
                        child: const Text('Passer l’introduction'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    ),
  );

  Widget _profileForm() => SingleChildScrollView(
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Retour à l’introduction',
                onPressed: _busy
                    ? null
                    : () => setState(() => _creating = false),
                icon: const Icon(Icons.arrow_back),
              ),
              const Spacer(),
              const BrandMark(size: 36),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Bienvenue chez vous.',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Un profil local. Aucun compte cloud.\nVotre histoire financière reste sur votre appareil.',
            style: TextStyle(color: Palette.muted, height: 1.7),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: _name,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'Votre prénom'),
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Comment vous appelez-vous ?'
                : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _currency,
            decoration: const InputDecoration(labelText: 'Devise du registre'),
            items: const [
              DropdownMenuItem(
                value: 'TND',
                child: Text('TND · Dinar tunisien'),
              ),
              DropdownMenuItem(value: 'EUR', child: Text('EUR · Euro')),
              DropdownMenuItem(
                value: 'USD',
                child: Text('USD · Dollar américain'),
              ),
            ],
            onChanged: _busy ? null : (v) => setState(() => _currency = v!),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _income,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Revenu mensuel de référence (facultatif)',
              helperText:
                  'Ne crée pas automatiquement un revenu dans votre registre.',
              helperMaxLines: 2,
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              try {
                Money.parse(v, currency: _currency);
                return null;
              } on FormatException catch (e) {
                return e.message;
              }
            },
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'PIN à 6 chiffres (facultatif)',
              helperText: 'Stocké sous forme dérivée dans le coffre sécurisé.',
            ),
            validator: (v) =>
                v == null || v.isEmpty || RegExp(r'^\d{6}$').hasMatch(v)
                ? null
                : 'Utilisez exactement 6 chiffres.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pinAgain,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(labelText: 'Confirmer le PIN'),
            validator: (v) =>
                v == _pin.text ? null : 'Les deux PIN doivent être identiques.',
          ),
          const SizedBox(height: 18),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _demo,
            title: const Text(
              'Explorer avec des données de démo',
              style: TextStyle(fontSize: 13),
            ),
            subtitle: const Text(
              'Données fictives clairement identifiées. Réinitialisez ensuite pour utiliser votre propre registre.',
              style: TextStyle(fontSize: 11, color: Palette.muted),
            ),
            onChanged: _busy ? null : (v) => setState(() => _demo = v),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                _error!,
                style: const TextStyle(color: Palette.rose, fontSize: 12),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _create,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_demo ? 'Explorer la démonstration' : 'C’est parti'),
          ),
          const SizedBox(height: 30),
        ],
      ),
    ),
  );
}
