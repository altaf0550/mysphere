import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/presentation/contact_phone_picker.dart';

class WhatsAppPhoneField extends StatelessWidget {
  const WhatsAppPhoneField({
    super.key,
    required this.controller,
    this.nameController,
    this.labelText = 'WhatsApp number (optional)',
    this.onChanged,
  });

  final TextEditingController controller;
  final TextEditingController? nameController;
  final String labelText;
  final VoidCallback? onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await pickContactPhone(context);
    if (picked == null || !context.mounted) return;
    controller.text = picked.phone;
    final nameCtrl = nameController;
    if (nameCtrl != null &&
        nameCtrl.text.trim().isEmpty &&
        picked.name != null) {
      nameCtrl.text = picked.name!;
    }
    onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      labelText: labelText,
      hintText: '98765 43210',
      icon: AppIcons.phone,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
        LengthLimitingTextInputFormatter(18),
      ],
      suffixIcon: IconButton(
        tooltip: 'Pick from contacts',
        onPressed: () => _pick(context),
        icon: Icon(AppIcons.contacts, color: context.textSecondary),
      ),
    );
  }
}
