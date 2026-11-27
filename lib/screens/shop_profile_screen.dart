import 'package:flutter/material.dart';

import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/components/common/async_view.dart';
import 'package:invenman/components/common/dialogs/confirm_dialog.dart';
import 'package:invenman/components/profile/profile_email_section.dart';
import 'package:invenman/components/profile/profile_form_bits.dart';
import 'package:invenman/components/profile/profile_invoice_section.dart';
import 'package:invenman/components/profile/profile_letterhead_section.dart';
import 'package:invenman/components/profile/profile_shop_details_section.dart';
import 'package:invenman/components/profile/shop_profile_fields.dart';
import 'package:invenman/controllers/shop_profile_controller.dart';
import 'package:invenman/services/media/image_service.dart';
import 'package:invenman/theme/app_ui.dart';

/// Pops with true after a successful save.
class ShopProfileScreen extends StatefulWidget {
  const ShopProfileScreen({super.key});

  @override
  State<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends State<ShopProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fields = ShopProfileFields();
  late final _controller = ShopProfileController(_fields);

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _fields.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    _controller.setPickingLogo(true);
    try {
      final path = await ImageService.pickAndProcessLogo(context: context);
      if (!mounted) {
        if (path != null) ImageService.deleteImageFile(path);
        return;
      }
      if (path != null) await _controller.stageLogo(path);
    } catch (e) {
      if (mounted) _snack(errorText(e));
    } finally {
      if (mounted) _controller.setPickingLogo(false);
    }
  }

  void _sendTest() {
    FocusScope.of(context).unfocus();
    _controller.sendTest();
  }

  Future<void> _save() async {
    final c = _controller;
    if (c.saving || c.loaded == null) return;
    FocusScope.of(context).unfocus();
    c.clearSaveError();
    if (!(_formKey.currentState?.validate() ?? false)) {
      c.markInvalid();
      return;
    }
    final saved = await c.save();
    if (!saved || !mounted) return;
    _snack('Profile saved.');
    Navigator.of(context).pop(true);
  }

  Future<void> _handlePop() async {
    if (!_controller.isDirty) {
      Navigator.of(context).pop(false);
      return;
    }
    final discard = await showConfirmDialog(
      context,
      title: 'Discard changes?',
      message: 'Your changes to the shop profile are not saved.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
    );
    if (discard && mounted) Navigator.of(context).pop(false);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handlePop();
      },
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final busy = _controller.saving || _controller.loaded == null;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Shop profile'),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton(
                    onPressed: busy ? null : _save,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
            body: SafeArea(child: _buildBody()),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    final cs = Theme.of(context).colorScheme;
    final c = _controller;

    if (c.loadError != null) {
      return AppErrorView(
        title: 'Shop profile could not be loaded',
        error: c.loadError!,
        onRetry: c.load,
      );
    }
    if (c.loaded == null) return const AppLoadingView();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUi.pageHPadding,
          12,
          AppUi.pageHPadding,
          AppUi.pageBottomPadding + 16,
        ),
        children: [
          if (c.saving) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
          ],
          if (c.saveError != null) ...[
            ProfileNotice(text: c.saveError!, color: cs.error),
            const SizedBox(height: 12),
          ],
          ProfileShopDetailsSection(fields: _fields),
          const SizedBox(height: AppUi.sectionGap),
          ProfileLetterheadSection(controller: c, onPickLogo: _pickLogo),
          const SizedBox(height: AppUi.sectionGap),
          ProfileInvoiceSection(controller: c),
          const SizedBox(height: AppUi.sectionGap),
          ProfileEmailSection(controller: c, onSendTest: _sendTest),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: c.saving ? null : _save,
            child: Text(c.saving ? 'Saving...' : 'Save profile'),
          ),
        ],
      ),
    );
  }
}
