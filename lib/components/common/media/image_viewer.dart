/// Fullscreen photo viewer for item images and installment documents. Open it
/// with [showImageViewer]; do not push [AppImageViewer] by hand.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:invenman/theme/app_ui.dart';

/// Does nothing when [paths] is empty. [initialIndex] is clamped.
Future<void> showImageViewer(
  BuildContext context, {
  required List<String> paths,
  int initialIndex = 0,
  String? title,
}) async {
  if (paths.isEmpty) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => AppImageViewer(
        paths: List.unmodifiable(paths),
        initialIndex: initialIndex,
        title: title,
      ),
    ),
  );
}

class AppImageViewer extends StatefulWidget {
  final List<String> paths;
  final int initialIndex;
  final String? title;

  const AppImageViewer({
    super.key,
    required this.paths,
    this.initialIndex = 0,
    this.title,
  });

  @override
  State<AppImageViewer> createState() => _AppImageViewerState();
}

class _AppImageViewerState extends State<AppImageViewer> {
  late final PageController _pageController;
  late int _index;

  int get _count => widget.paths.length;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, _count - 1);
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final target = _index + delta;
    if (target < 0 || target >= _count) return;
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _navButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton.filledTonal(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 30),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.12),
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.05),
        disabledForegroundColor: Colors.white24,
        minimumSize: const Size(48, 48),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final cacheWidth = (size.width * MediaQuery.devicePixelRatioOf(context))
        .round();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(1),
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: widget.title == null
                ? null
                : Text(
                    widget.title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          body: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: _count,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (_, index) => InteractiveViewer(
                  minScale: 0.9,
                  maxScale: 4,
                  child: Center(
                    child: Image.file(
                      File(widget.paths[index]),
                      fit: BoxFit.contain,
                      cacheWidth: cacheWidth,
                      semanticLabel: 'Photo ${index + 1} of $_count',
                      errorBuilder: (_, _, _) => const _MissingImage(),
                    ),
                  ),
                ),
              ),
              if (_count > 1) ...[
                Positioned(
                  left: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _navButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Previous photo',
                      onPressed: _index > 0 ? () => _go(-1) : null,
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _navButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Next photo',
                      onPressed: _index < _count - 1 ? () => _go(1) : null,
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppUi.pillRadius),
                        ),
                        child: Text(
                          '${_index + 1} of $_count',
                          style: AppUi.figure(
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.broken_image_outlined, size: 64, color: Colors.white70),
        SizedBox(height: 12),
        Text(
          'This photo could not be opened.',
          style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
