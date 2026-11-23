import 'dart:io';

import 'package:path_provider/path_provider.dart';

abstract final class ReceiptStore {
  static Future<void> clear() async {
    final support = await getApplicationSupportDirectory();
    final receipts = Directory('${support.path}/receipts').absolute;
    // The deletion target is the explicitly owned receipt directory, never an imported path.
    if (receipts.parent.absolute.path != support.absolute.path) {
      throw StateError('Chemin de reçus invalide.');
    }
    if (await receipts.exists()) await receipts.delete(recursive: true);
  }
}
