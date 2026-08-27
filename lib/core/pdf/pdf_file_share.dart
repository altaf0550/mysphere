import 'dart:io';
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class PdfShareResult {
  const PdfShareResult({
    required this.fileName,
    required this.savedPath,
  });

  final String fileName;
  final String savedPath;
}

class PdfFileShare {
  const PdfFileShare();

  Future<PdfShareResult> saveAndShare({
    required List<int> bytes,
    required String fileName,
    required String folderName,
    required String subject,
    required String text,
    Rect? shareOrigin,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$folderName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final saved = File('${dir.path}/$fileName');
    await saved.writeAsBytes(bytes, flush: true);

    final tmp = await getTemporaryDirectory();
    final shareFile = File('${tmp.path}/$fileName');
    await shareFile.writeAsBytes(bytes, flush: true);

    try {
      await Share.shareXFiles(
        [
          XFile(
            shareFile.path,
            mimeType: 'application/pdf',
            name: fileName,
          ),
        ],
        subject: subject,
        text: text,
        sharePositionOrigin: shareOrigin,
      );
    } catch (_) {
      // File is already saved in app documents for Files / share later.
    }

    return PdfShareResult(fileName: fileName, savedPath: saved.path);
  }
}
