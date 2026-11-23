import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../data/repositories/ledger_repository.dart';
import '../transactions/entry_editor.dart';
import 'receipt_parser.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});
  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  bool busy = false;
  String? imagePath, error;
  ReceiptDraft? draft;
  bool get supported => Platform.isAndroid || Platform.isIOS;

  Future<void> pick(ImageSource source, String currency) async {
    setState(() {
      busy = true;
      error = null;
      draft = null;
    });
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2200,
      );
      if (image == null) return;
      final directory = await getApplicationSupportDirectory();
      final receipts = Directory('${directory.path}/receipts');
      await receipts.create(recursive: true);
      final extension = image.path.toLowerCase().endsWith('.png')
          ? 'png'
          : 'jpg';
      final path = '${receipts.path}/${LedgerRepository.uuid.v4()}.$extension';
      await image.saveTo(path);
      if (mounted) setState(() => imagePath = path);
      if (!supported) {
        throw const FormatException(
          'L’OCR est disponible sur Android et iOS. Utilisez la saisie manuelle sur cette plateforme.',
        );
      }
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final result = await recognizer.processImage(
          InputImage.fromFilePath(path),
        );
        if (result.text.trim().isEmpty) {
          throw const FormatException(
            'Aucun texte lisible. Essayez une photo nette, bien éclairée et prise de face, ou saisissez le montant manuellement.',
          );
        }
        if (mounted) {
          setState(
            () => draft = ReceiptParser.parse(result.text, currency: currency),
          );
        }
      } finally {
        await recognizer.close();
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException ? e.message : 'La photo ou la reconnaissance est indisponible. Vérifiez les permissions et utilisez la saisie manuelle si nécessaire.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) => ContentPage(
      children: [
        const PageHeading(
          'Un reçu. Et c’est plus clair.',
          'Photographiez, vérifiez, confirmez. Vous gardez le dernier mot.',
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 230,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Palette.violet.withValues(alpha: .05),
                  border: Border.all(
                    color: Palette.violet.withValues(alpha: .2),
                  ),
                ),
                child: imagePath == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.document_scanner_outlined,
                            size: 65,
                            color: Palette.violet,
                          ),
                          SizedBox(height: 20),
                          Text(
                            'Chaque reçu a sa place.',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'OCR latin local · sans envoi vers un serveur',
                            style: TextStyle(
                              fontSize: 11,
                              color: Palette.muted,
                            ),
                          ),
                        ],
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.file(
                          File(imagePath!),
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) =>
                              const Center(child: Text('Aperçu indisponible')),
                        ),
                      ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  if (supported)
                    FilledButton.icon(
                      onPressed: busy
                          ? null
                          : () => pick(
                              ImageSource.camera,
                              ledger.profile.currency,
                            ),
                      icon: const Icon(Icons.camera_alt_outlined, size: 19),
                      label: const Text('Prendre une photo'),
                    ),
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => pick(
                            ImageSource.gallery,
                            ledger.profile.currency,
                          ),
                    icon: const Icon(Icons.photo_library_outlined, size: 19),
                    label: const Text('Importer une image'),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => showEntryEditor(context, receipt: imagePath),
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    label: const Text('Saisie manuelle'),
                  ),
                ],
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: LinearProgressIndicator(),
                ),
              if (!supported)
                const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: Text(
                    'OCR indisponible sur cette plateforme. L’import d’image et la saisie manuelle restent disponibles.',
                    style: TextStyle(
                      color: Palette.muted,
                      fontSize: 12,
                      height: 1.7,
                    ),
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Text(
                    error!,
                    style: const TextStyle(
                      color: Palette.rose,
                      fontSize: 12,
                      height: 1.7,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (draft != null) ...[
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle(
                  'Vérifions ensemble',
                  subtitle:
                      'Suggestions OCR à confirmer ; aucune dépense créée',
                ),
                Text(
                  draft!.merchant,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  draft!.amount == null
                      ? 'Total non identifié · saisie requise'
                      : ledger.money(draft!.amount!),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Palette.violet,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Catégorie suggérée : ${ledger.category(draft!.categoryId).name}',
                  style: const TextStyle(fontSize: 12, color: Palette.muted),
                ),
                const SizedBox(height: 20),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text(
                    'Voir le texte reconnu',
                    style: TextStyle(fontSize: 12),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: SelectableText(
                        draft!.text,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Palette.muted,
                          height: 1.7,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () async {
                    final saved = await showEntryEditor(
                      context,
                      suggestedAmount: draft!.amount,
                      suggestedMerchant: draft!.merchant,
                      receipt: imagePath,
                      categoryId: draft!.categoryId,
                    );
                    if (saved && mounted) {
                      setState(() {
                        draft = null;
                        imagePath = null;
                      });
                      if (context.mounted) {
                        toast(
                          context,
                          'Reçu confirmé et opération enregistrée.',
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Revoir les champs et enregistrer'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        const Text(
          'Les tickets flous, les séparateurs de milliers et les reçus non latins peuvent nécessiter une correction. Les images restent dans le stockage privé de l’application.',
          style: TextStyle(color: Palette.muted, fontSize: 11, height: 1.7),
        ),
      ],
    ),
  );
}
