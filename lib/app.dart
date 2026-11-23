import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/router/app_router.dart';
import 'core/session.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/components.dart';
import 'features/authentication/pin_page.dart';
import 'features/onboarding/onboarding_page.dart';

class MoneyMindApp extends ConsumerStatefulWidget {
  const MoneyMindApp({
    super.key,
    this.skipSplash = false,
    this.skipSecurityBootstrap = false,
  });
  final bool skipSplash, skipSecurityBootstrap;
  @override
  ConsumerState<MoneyMindApp> createState() => _MoneyMindAppState();
}

class _MoneyMindAppState extends ConsumerState<MoneyMindApp>
    with WidgetsBindingObserver {
  bool ready = false;
  String? bootError;
  DateTime? pausedAt;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      if (!widget.skipSplash) {
        await Future<void>.delayed(const Duration(milliseconds: 900));
      }
      if (!widget.skipSecurityBootstrap &&
          await ref.read(securityProvider).hasPin) {
        ref.read(sessionLockProvider.notifier).lock();
      }
      if (mounted) setState(() => ready = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => bootError = 'Le stockage sécurisé ne répond pas. Déverrouillez votre appareil et réessayez.',
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      pausedAt ??= DateTime.now();
    }
    if (state == AppLifecycleState.resumed) {
      final previous = pausedAt;
      pausedAt = null;
      if (previous != null &&
          DateTime.now().difference(previous).inSeconds >= 30) {
        _resume();
      }
    }
  }

  Future<void> _resume() async {
    try {
      if (await ref.read(securityProvider).hasPin && mounted) {
        ref.read(sessionLockProvider.notifier).lock();
      }
      await ref.read(ledgerProvider.notifier).reload();
    } catch (_) {
      // Fail closed when the keychain cannot be read after backgrounding.
      if (mounted) ref.read(sessionLockProvider.notifier).lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(ledgerProvider);
    final profile = ledger.asData?.value.profile;
    final locked = ref.watch(sessionLockProvider);
    return MaterialApp.router(
      title: 'MoneyMind',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: switch (profile?.theme) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      },
      routerConfig: appRouter,
      builder: (context, child) {
        Widget gate(Widget page) => Navigator(
          pages: [MaterialPage<void>(child: page)],
          onDidRemovePage: (_) {},
        );
        if (bootError != null) {
          return gate(
            Scaffold(
              body: EmptyState(
                'Votre coffre est indisponible',
                bootError!,
                action: FilledButton(
                  onPressed: () {
                    setState(() => bootError = null);
                    _bootstrap();
                  },
                  child: const Text('Réessayer'),
                ),
              ),
            ),
          );
        }
        if (!ready || ledger.isLoading) return gate(const _Splash());
        if (ledger.hasError) {
          return gate(
            Scaffold(
              body: EmptyState(
                'Impossible d’ouvrir votre registre',
                'Aucune donnée n’a été remplacée. Réessayez après avoir vérifié le stockage disponible.',
                action: FilledButton(
                  onPressed: () => ref.invalidate(ledgerProvider),
                  child: const Text('Réessayer'),
                ),
              ),
            ),
          );
        }
        if (!(profile?.onboarded ?? false)) return gate(const OnboardingPage());
        if (locked) {
          return gate(
            PinPage(
              biometrics: profile?.biometrics ?? false,
              onUnlock: () => ref.read(sessionLockProvider.notifier).unlock(),
            ),
          );
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Opacity(
          opacity: value,
          child: Transform.scale(
            scale: .85 + value * .15,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandMark(size: 84),
                SizedBox(height: 26),
                Text(
                  'MoneyMind',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                SizedBox(height: 12),
                Eyebrow('L’esprit libre, côté finances', color: Palette.violet),
                SizedBox(height: 35),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
