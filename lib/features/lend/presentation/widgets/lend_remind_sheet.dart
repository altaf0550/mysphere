import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/domain/lend_reminder_message.dart';
import 'package:mysphere/features/lend/domain/whatsapp_phone.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/whatsapp_reminder_launcher.dart';

const _whatsAppGreen = Color(0xFF25D366);

Future<void> showLendRemindSheet(
  BuildContext context,
  WidgetRef ref,
  LendRecord record,
) {
  return AppDialogManager.showBottomSheet(
    context,
    title: 'Remind ${record.personName}',
    child: _LendRemindSheetBody(record: record),
  );
}

class _LendRemindSheetBody extends ConsumerStatefulWidget {
  const _LendRemindSheetBody({required this.record});

  final LendRecord record;

  @override
  ConsumerState<_LendRemindSheetBody> createState() =>
      _LendRemindSheetBodyState();
}

class _LendRemindSheetBodyState extends ConsumerState<_LendRemindSheetBody> {
  late final TextEditingController _phoneController;
  late final TextEditingController _messageController;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    final money = ref.read(currencyFormatterProvider);
    _phoneController = TextEditingController(
      text: widget.record.contactPhone ?? '',
    );
    _messageController = TextEditingController(
      text: buildLendReminderMessage(
        widget.record,
        formatMoney: money.format,
      ),
    );
    _phoneController.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneController.removeListener(_onChanged);
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String get _phoneRaw => _phoneController.text;
  String? get _destination => whatsAppDestinationDigits(_phoneRaw);
  bool get _hasNumber => _destination != null;
  bool get _phoneIncomplete {
    final digits = storedContactPhone(_phoneRaw);
    return digits != null && _destination == null;
  }

  Future<void> _persistPhoneIfNeeded() async {
    final stored = storedContactPhone(_phoneRaw);
    if (stored == widget.record.contactPhone) return;
    await ref.read(lendControllerProvider.notifier).saveContactPhone(
          widget.record,
          stored,
        );
  }

  Future<void> _openWhatsApp() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _opening) return;
    setState(() => _opening = true);
    try {
      await _persistPhoneIfNeeded();
      await launchWhatsAppReminder(
        message: message,
        phone: _phoneRaw,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _share() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _opening) return;
    setState(() => _opening = true);
    try {
      await _persistPhoneIfNeeded();
      await shareReminderMessage(message);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _whatsAppGreen.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _whatsAppGreen.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _whatsAppGreen.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.chat_outlined,
                    color: _whatsAppGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Opens WhatsApp — you tap Send',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Review the message in WhatsApp. Nothing is sent automatically.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.textSecondary,
                              height: 1.35,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppTextField(
            controller: _phoneController,
            labelText: 'WhatsApp number',
            hintText: '98765 43210',
            icon: AppIcons.phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]')),
              LengthLimitingTextInputFormatter(16),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _phoneIncomplete
                ? 'Enter a 10-digit Indian number, or include the country code.'
                : _hasNumber
                    ? 'Chat will open with this number.'
                    : 'Optional. Without a number, WhatsApp will ask you to pick a chat.',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: _phoneIncomplete
                      ? context.outflowColor
                      : context.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _messageController,
            labelText: 'Message',
            icon: Icons.edit_note_outlined,
            maxLines: 8,
            minLines: 5,
          ),
          const SizedBox(height: 20),
          AnimatedButton(
            label: 'Open WhatsApp',
            icon: Icons.chat_outlined,
            color: _whatsAppGreen,
            isLoading: _opening,
            onPressed: _opening || _phoneIncomplete ? null : _openWhatsApp,
          ),
          const SizedBox(height: 10),
          AnimatedButton(
            label: 'Share via other apps',
            icon: Icons.ios_share_outlined,
            isOutlined: true,
            onPressed: _opening ? null : _share,
          ),
        ],
      ),
    );
  }
}
