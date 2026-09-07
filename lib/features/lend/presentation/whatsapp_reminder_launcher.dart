import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mysphere/features/lend/domain/whatsapp_phone.dart';

Future<void> launchWhatsAppReminder({
  required String message,
  String? phone,
}) async {
  final digits = whatsAppDestinationDigits(phone);
  final encoded = Uri.encodeComponent(message);
  final uri = Uri.parse(
    digits != null
        ? 'https://wa.me/$digits?text=$encoded'
        : 'https://wa.me/?text=$encoded',
  );
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (opened) return;
  await Share.share(message);
}

Future<void> shareReminderMessage(String message) {
  return Share.share(message);
}
