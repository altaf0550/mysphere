import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_contact_picker_plus/flutter_native_contact_picker_plus.dart';
import 'package:flutter_native_contact_picker_plus/model/contact_model.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/features/lend/domain/whatsapp_phone.dart';

class PickedContactPhone {
  const PickedContactPhone({required this.phone, this.name});

  final String phone;
  final String? name;
}

Future<PickedContactPhone?> pickContactPhone(BuildContext context) async {
  try {
    final picker = FlutterContactPickerPlus();
    Contact? contact;
    try {
      contact = await picker.selectPhoneNumber();
    } on MissingPluginException {
      contact = await picker.selectContact();
    } on UnimplementedError {
      contact = await picker.selectContact();
    }

    if (contact == null) return null;

    final candidates = usableContactPhones([
      contact.selectedPhoneNumber,
      contact.mobilePhoneNumber,
      ...?contact.phoneNumbers,
      contact.workPhoneNumber,
      contact.homePhoneNumber,
    ]);

    if (candidates.isEmpty) {
      if (context.mounted) {
        await AppDialogManager.error(
          context,
          title: 'No phone number',
          message: 'That contact has no phone number to use on WhatsApp.',
        );
      }
      return null;
    }

    var phone = contact.selectedPhoneNumber == null
        ? null
        : storedContactPhone(contact.selectedPhoneNumber);
    if (phone == null || !candidates.contains(phone)) {
      phone = candidates.first;
    }
    if (candidates.length > 1 && contact.selectedPhoneNumber == null) {
      if (!context.mounted) return null;
      final chosen = await _choosePhone(context, candidates);
      if (chosen == null) return null;
      phone = chosen;
    }

    final name = contact.fullName?.trim();
    return PickedContactPhone(
      phone: phone,
      name: (name == null || name.isEmpty) ? null : name,
    );
  } on PlatformException catch (e) {
    if (_isCancel(e) || !context.mounted) return null;
    await AppDialogManager.error(
      context,
      title: 'Could not open contacts',
      message: 'You can still type the number.',
    );
    return null;
  } catch (_) {
    return null;
  }
}

bool _isCancel(PlatformException error) {
  final code = error.code.toLowerCase();
  final message = (error.message ?? '').toLowerCase();
  return code.contains('cancel') || message.contains('cancel');
}

Future<String?> _choosePhone(BuildContext context, List<String> phones) {
  if (!context.mounted) return Future.value(null);
  return AppDialogManager.showBottomSheet<String>(
    context,
    title: 'Which number?',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Builder(
        builder: (sheetContext) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final phone in phones)
                ListTile(
                  leading: const Icon(Icons.phone_outlined),
                  title: Text(phone),
                  onTap: () => Navigator.pop(sheetContext, phone),
                ),
            ],
          );
        },
      ),
    ),
  );
}
