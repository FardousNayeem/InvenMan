/// Loading and load-failure states for screens and lists.
/// [AppLoadingView]: first load. [AppErrorView]: first load failed, nothing
/// to show. [AppErrorBanner]: a reload failed but older data is still shown.
library;

import 'package:flutter/material.dart';

import 'package:invenman/app/core/error_text.dart';
import 'package:invenman/theme/app_ui.dart';

class AppLoadingView extends StatelessWidget {
  final String? label;

  const AppLoadingView({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (label != null) ...[
            const SizedBox(height: 14),
            Text(
              label!,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Always scrollable, so it can sit directly in an Expanded or under a
/// RefreshIndicator. Pass [onRefresh] to get pull to refresh as well.
class AppErrorView extends StatelessWidget {
  /// For example "Inventory could not be loaded".
  final String title;
  final Object error;
  final VoidCallback? onRetry;
  final Future<void> Function()? onRefresh;
  final String retryLabel;
  final EdgeInsetsGeometry padding;

  const AppErrorView({
    super.key,
    required this.title,
    required this.error,
    this.onRetry,
    this.onRefresh,
    this.retryLabel = 'Try again',
    this.padding = const EdgeInsets.fromLTRB(
      AppUi.pageHPadding,
      8,
      AppUi.pageHPadding,
      AppUi.pageBottomPadding,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: [
        AppEmptyState(
          icon: Icons.error_outline_rounded,
          title: title,
          message: errorText(error),
          action: onRetry == null
              ? null
              : FilledButton.tonalIcon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(retryLabel),
                ),
        ),
      ],
    );

    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

class AppErrorBanner extends StatelessWidget {
  final Object error;

  /// Sentence placed before the error text.
  final String lead;
  final VoidCallback? onRetry;
  final String retryLabel;

  const AppErrorBanner({
    super.key,
    required this.error,
    this.lead = 'Could not refresh.',
    this.onRetry,
    this.retryLabel = 'Try again',
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(AppUi.innerRadius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '$lead ${errorText(error)}',
                style: TextStyle(
                  color: cs.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: cs.onErrorContainer),
              child: Text(retryLabel),
            ),
        ],
      ),
    );
  }
}
