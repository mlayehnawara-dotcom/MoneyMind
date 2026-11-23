import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/session.dart';
import '../../core/services/receipt_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor.dart';
import '../../data/models.dart';
import '../../data/repositories/ledger_repository.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final profile = ledger.profile;
      final security = ref.read(securityProvider);
      Future<void> update(Profile value) =>
          ref.read(ledgerProvider.notifier).mutate((r) => r.saveProfile(value));
      Future<void> editProfile() => showEditor(
        context,
        title: 'Votre profil',
        currency: profile.currency,
        fields: [
          FieldSpec('name', 'Votre prénom', initial: profile.name),
          FieldSpec(
            'income',
            'Revenu mensuel de référence',
            initial: profile.income == 0
                ? ''
                : Money.input(profile.income, currency: profile.currency),
            money: true,
            optional: true,
            helper:
                'Indication personnelle ; ne crée aucun revenu comptabilisé.',
          ),
          FieldSpec(
            'currency',
            'Devise du registre',
            initial: profile.currency,
            options: const {
              'TND': 'TND · Dinar tunisien',
              'EUR': 'EUR · Euro',
              'USD': 'USD · Dollar',
            },
            helper: 'Modifiable sur un registre vide uniquement. Aucun taux de change n’est appliqué.',
          ),
        ],
        onSave: (v) => update(
          profile.copyWith(
            name: v['name']!,
            income: v['income']!.isEmpty
                ? 0
                : Money.parse(v['income']!, currency: profile.currency),
            currency: v['currency']!,
          ),
        ),
      );

      Future<void> changePin({bool remove = false}) async {
        final exists = await security.hasPin;
        if (!context.mounted) return;
        await showEditor(
          context,
          title: remove
              ? 'Désactiver le PIN'
              : exists
              ? 'Modifier le PIN'
              : 'Protéger mon espace',
          fields: [
            if (exists) const FieldSpec('current', 'PIN actuel', secret: true),
            if (!remove) ...[
              FieldSpec(
                'pin',
                'Nouveau PIN · 6 chiffres',
                secret: true,
                validator: (v) => RegExp(r'^\d{6}$').hasMatch(v)
                    ? null
                    : 'Utilisez exactement 6 chiffres.',
              ),
              const FieldSpec(
                'confirmation',
                'Confirmer le nouveau PIN',
                secret: true,
              ),
            ],
          ],
          onSave: (v) async {
            if (exists && !await security.verify(v['current']!)) {
              throw const FormatException('Le PIN actuel ne correspond pas.');
            }
            if (remove) {
              await security.removePin();
              await update(profile.copyWith(biometrics: false));
            } else {
              if (v['pin'] != v['confirmation']) {
                throw const FormatException('Les PIN doivent être identiques.');
              }
              await security.setPin(v['pin']!);
            }
            await ref.read(ledgerProvider.notifier).reload();
          },
        );
      }

      return ContentPage(
        children: [
          const PageHeading(
            'Un espace à votre image',
            'Vos préférences. Votre confidentialité. Votre contrôle.',
          ),
          Panel(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Palette.purple.withValues(alpha: .2),
                  child: Text(
                    profile.name.characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 26,
                      color: Palette.violet,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${profile.currency} · Profil local${profile.demo ? ' · Démonstration' : ''}',
                        style: const TextStyle(
                          color: Palette.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Modifier mon profil',
                  onPressed: editProfile,
                  icon: const Icon(Icons.edit_outlined, color: Palette.violet),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('Une ambiance qui vous ressemble'),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'dark',
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Sombre'),
                    ),
                    ButtonSegment(
                      value: 'light',
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Clair'),
                    ),
                    ButtonSegment(
                      value: 'system',
                      icon: Icon(Icons.brightness_auto_outlined),
                      label: Text('Auto'),
                    ),
                  ],
                  selected: {profile.theme},
                  onSelectionChanged: (v) => attempt(
                    context,
                    () => update(profile.copyWith(theme: v.first)),
                  ),
                ),
                const SizedBox(height: 20),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.translate_rounded, color: Palette.violet),
                  title: Text('Français', style: TextStyle(fontSize: 14)),
                  subtitle: Text(
                    'Langue de cette version',
                    style: TextStyle(fontSize: 11, color: Palette.muted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('Votre tranquillité, protégée'),
                FutureBuilder<bool>(
                  future: security.hasPin,
                  builder: (context, snapshot) {
                    final hasPin = snapshot.data ?? false;
                    return Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.lock_outline_rounded,
                            color: Palette.violet,
                          ),
                          title: Text(
                            hasPin ? 'Protection PIN active' : 'Activer un PIN',
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: const Text(
                            'Verrouillage au démarrage et après 30 s en arrière-plan',
                            style: TextStyle(
                              fontSize: 11,
                              color: Palette.muted,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: snapshot.hasData ? changePin : null,
                        ),
                        if (hasPin)
                          Wrap(
                            spacing: 10,
                            children: [
                              OutlinedButton(
                                onPressed: () => ref
                                    .read(sessionLockProvider.notifier)
                                    .lock(),
                                child: const Text('Verrouiller maintenant'),
                              ),
                              TextButton(
                                onPressed: () => changePin(remove: true),
                                child: const Text('Désactiver le PIN'),
                              ),
                            ],
                          ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Déverrouillage biométrique',
                            style: TextStyle(fontSize: 14),
                          ),
                          subtitle: const Text(
                            'Capteur compatible requis ; le PIN reste disponible',
                            style: TextStyle(
                              fontSize: 11,
                              color: Palette.muted,
                            ),
                          ),
                          value: profile.biometrics,
                          onChanged: !hasPin
                              ? null
                              : (value) => attempt(context, () async {
                                  if (value &&
                                      (!await security.biometricsAvailable ||
                                          !await security.unlockBiometric())) {
                                    throw const FormatException(
                                      'Aucune biométrie disponible ou authentification annulée.',
                                    );
                                  }
                                  await update(
                                    profile.copyWith(biometrics: value),
                                  );
                                }),
                        ),
                      ],
                    );
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Notifications financières',
                    style: TextStyle(fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Les alertes restent aussi disponibles dans l’application',
                    style: TextStyle(fontSize: 11, color: Palette.muted),
                  ),
                  value: profile.notifications,
                  onChanged: (v) => attempt(context, () async {
                    final notifications = ref.read(notificationProvider);
                    if (v && !await notifications.enable()) {
                      throw const FormatException(
                        'Les notifications ne sont pas autorisées sur cet appareil.',
                      );
                    }
                    if (!v) await notifications.disable();
                    await update(profile.copyWith(notifications: v));
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('Des catégories à votre mesure'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ledger.categories
                      .map(
                        (c) => Chip(
                          label: Text(
                            c.name,
                            style: const TextStyle(fontSize: 11),
                          ),
                          avatar: Icon(
                            categoryIcon(c.icon),
                            size: 15,
                            color: Color(c.color),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => showEditor(
                    context,
                    title: 'Nouvelle catégorie',
                    fields: [
                      const FieldSpec('name', 'Nom de la catégorie'),
                      FieldSpec(
                        'icon',
                        'Icône',
                        initial: 'more',
                        options: {
                          for (final c in defaultCategories) c.icon: c.name,
                        },
                      ),
                    ],
                    onSave: (v) => ref
                        .read(ledgerProvider.notifier)
                        .mutate(
                          (r) => r.saveCategory(
                            Category(
                              LedgerRepository.uuid.v4(),
                              v['name']!,
                              v['icon']!,
                              Palette.violet.toARGB32(),
                            ),
                          ),
                        ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Créer une catégorie'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('Vos données vous appartiennent'),
                _SettingRow(
                  Icons.file_download_outlined,
                  'Exporter une sauvegarde JSON',
                  'Fichier lisible, sans PIN ni images de reçus.',
                  () => attempt(context, () async {
                    final json = await ref
                        .read(repositoryProvider)
                        .exportJson();
                    final result = await FilePicker.saveFile(
                      fileName:
                          'moneymind-${DateTime.now().toIso8601String().substring(0, 10)}.json',
                      bytes: Uint8List.fromList(utf8.encode(json)),
                      mimeType: 'application/json',
                      dialogTitle: 'Enregistrer votre sauvegarde MoneyMind',
                    );
                    if (result != null && context.mounted) {
                      toast(
                        context,
                        'Sauvegarde enregistrée. Conservez ce fichier financier dans un endroit privé.',
                      );
                    }
                  }),
                ),
                _SettingRow(
                  Icons.file_upload_outlined,
                  'Restaurer une sauvegarde',
                  'Remplace le registre après confirmation. Import atomique.',
                  () => attempt(context, () async {
                    final file = await FilePicker.pickFile(
                      type: FileType.custom,
                      allowedExtensions: ['json'],
                    );
                    if (file == null) return;
                    if ((await file.length() ?? 0) > 10000000) {
                      throw const FormatException('Fichier supérieur à 10 Mo.');
                    }
                    final text = utf8.decode(await file.readAsBytes());
                    if (!context.mounted ||
                        !await confirm(
                          context,
                          'Remplacer votre registre ?',
                          'Les données actuelles seront remplacées par la sauvegarde sélectionnée. Votre PIN reste celui de cet appareil. Les images de reçus ne sont pas restaurées.',
                        )) {
                      return;
                    }
                    await ref
                        .read(ledgerProvider.notifier)
                        .mutate((r) => r.importJson(text, DateTime.now()));
                    await ref.read(notificationProvider).disable();
                    await ReceiptStore.clear();
                    if (context.mounted) {
                      toast(context, 'Sauvegarde restaurée.');
                    }
                  }),
                ),
                if (ledger.entries.isEmpty &&
                    ledger.goals.isEmpty &&
                    ledger.budgets.isEmpty &&
                    ledger.recurring.isEmpty)
                  _SettingRow(
                    Icons.science_outlined,
                    'Charger une démonstration',
                    'Six mois de données fictives, clairement identifiées.',
                    () async {
                      if (await confirm(
                            context,
                            'Explorer la démonstration ?',
                            'Des données fictives seront ajoutées et le mode démo sera affiché dans toute l’application.',
                          ) &&
                          context.mounted) {
                        await attempt(
                          context,
                          () => ref
                              .read(ledgerProvider.notifier)
                              .mutate(
                                (r) => r.createDemo(profile, DateTime.now()),
                              ),
                        );
                      }
                    },
                  ),
                _SettingRow(
                  Icons.delete_outline_rounded,
                  'Réinitialiser cet appareil',
                  'Efface le registre et la protection locale.',
                  () async {
                    if (!await confirm(
                          context,
                          'Effacer toutes les données ?',
                          'Cette action est irréversible. Exportez une sauvegarde si vous souhaitez conserver ce registre.',
                        ) ||
                        !context.mounted) {
                      return;
                    }
                    if (await security.hasPin) {
                      if (!context.mounted) return;
                      await showEditor(
                        context,
                        title: 'Confirmer la réinitialisation',
                        fields: const [
                          FieldSpec('pin', 'Votre PIN', secret: true),
                        ],
                        saveLabel: 'Tout effacer',
                        onSave: (v) async {
                          if (!await security.verify(v['pin']!)) {
                            throw const FormatException('PIN incorrect.');
                          }
                          await ReceiptStore.clear();
                          await security.removePin();
                          await ref.read(notificationProvider).disable();
                          await ref
                              .read(ledgerProvider.notifier)
                              .mutate((r) => r.reset());
                        },
                      );
                    } else {
                      if (!context.mounted) return;
                      await attempt(context, () async {
                        await ReceiptStore.clear();
                        await ref.read(notificationProvider).disable();
                        await ref
                            .read(ledgerProvider.notifier)
                            .mutate((r) => r.reset());
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'MoneyMind 1.0 · Conçu pour garder l’esprit libre\nRegistre local SQLite · Sans compte ni service payant',
              textAlign: TextAlign.center,
              style: TextStyle(color: Palette.muted, fontSize: 11, height: 1.8),
            ),
          ),
        ],
      );
    },
  );
}

class _SettingRow extends StatelessWidget {
  const _SettingRow(this.icon, this.title, this.subtitle, this.onTap);
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 6),
    leading: Icon(icon, color: Palette.violet),
    title: Text(title, style: const TextStyle(fontSize: 13)),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: Palette.muted, height: 1.5),
      ),
    ),
    trailing: const Icon(Icons.chevron_right, size: 18),
    onTap: onTap,
  );
}
