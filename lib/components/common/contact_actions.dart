/// Call, SMS and WhatsApp buttons for a customer phone number. Renders
/// nothing while sensitive values are hidden or the number is unusable.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:invenman/app/core/phone_number.dart';
import 'package:invenman/app/providers/privacy_provider.dart';

class ContactActions extends StatelessWidget {
  final String phone;
  final String? whatsAppMessage;
  final bool compact;

  const ContactActions({
    super.key,
    required this.phone,
    this.whatsAppMessage,
    this.compact = false,
  });

  static const String _launchFailed =
      'No app can open this. Copy the number instead.';

  // Desktop builds have no dialer or SMS app to hand a tel: or sms: link to.
  static bool get _hasDialer {
    if (kIsWeb) return true;
    return switch (defaultTargetPlatform) {
      TargetPlatform.linux ||
      TargetPlatform.windows ||
      TargetPlatform.macOS => false,
      _ => true,
    };
  }

  Future<void> _open(
    BuildContext context,
    Uri uri, {
    LaunchMode mode = LaunchMode.platformDefault,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: mode);
    } on PlatformException {
      opened = false;
    }
    if (!opened) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(_launchFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (context.watch<PrivacyProvider>().hideSensitiveValues) {
      return const SizedBox.shrink();
    }

    final dial = _hasDialer ? PhoneNumber.normalizeForDial(phone) : null;
    final waDigits = PhoneNumber.toWhatsAppDigits(phone);
    if (dial == null && waDigits == null) return const SizedBox.shrink();

    final message = whatsAppMessage?.trim() ?? '';
    final waUri = waDigits == null
        ? null
        : Uri.parse(
            message.isEmpty
                ? 'https://wa.me/$waDigits'
                : 'https://wa.me/$waDigits?text=${Uri.encodeComponent(message)}',
          );

    return Wrap(
      spacing: compact ? 2 : 8,
      runSpacing: 4,
      children: [
        if (dial != null) ...[
          _ContactButton(
            icon: Icons.call_outlined,
            tooltip: 'Call',
            semanticLabel: 'Call customer',
            compact: compact,
            onPressed: () => _open(context, Uri(scheme: 'tel', path: dial)),
          ),
          _ContactButton(
            icon: Icons.sms_outlined,
            tooltip: 'Send SMS',
            semanticLabel: 'Send SMS to customer',
            compact: compact,
            onPressed: () => _open(context, Uri(scheme: 'sms', path: dial)),
          ),
        ],
        if (waUri != null)
          _ContactButton(
            icon: Icons.chat_outlined,
            tooltip: 'WhatsApp',
            semanticLabel: 'Message customer on WhatsApp',
            compact: compact,
            onPressed: () =>
                _open(context, waUri, mode: LaunchMode.externalApplication),
          ),
      ],
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final String semanticLabel;
  final bool compact;
  final VoidCallback onPressed;

  const _ContactButton({
    required this.icon,
    required this.tooltip,
    required this.semanticLabel,
    required this.compact,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final side = compact ? 40.0 : 44.0;

    return Semantics(
      button: true,
      label: semanticLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon),
        iconSize: compact ? 19 : 21,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tightFor(width: side, height: side),
        style: IconButton.styleFrom(
          foregroundColor: cs.primary,
          backgroundColor: compact ? null : cs.primary.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}
