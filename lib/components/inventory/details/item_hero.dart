import 'dart:io';

import 'package:flutter/material.dart';

import 'package:invenman/components/common/hero_placeholder.dart';
import 'package:invenman/theme/app_ui.dart';

/// Collapsing app bar with the selected photo, or the category when there is
/// no photo.
class ItemDetailsAppBar extends StatelessWidget {
  final String title;
  final String category;
  final String? imagePath;
  final VoidCallback? onImageTap;

  const ItemDetailsAppBar({
    super.key,
    required this.title,
    required this.category,
    required this.imagePath,
    this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: 390,
      backgroundColor: cs.surface,
      surfaceTintColor: cs.surfaceTint,
      leading: AppHeaderIconButton(
        icon: Icons.arrow_back_rounded,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(
          start: 20,
          end: 20,
          bottom: 18,
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.65,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            _HeroImage(path: imagePath, category: category, onTap: onImageTap),
            // Flat band so the white title stays readable over photos.
            Align(
              alignment: Alignment.bottomCenter,
              child: IgnorePointer(
                child: Container(
                  height: 64,
                  color: Colors.black.withValues(alpha: 0.38),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  final String? path;
  final String category;
  final VoidCallback? onTap;

  const _HeroImage({required this.path, required this.category, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final placeholder = HeroPlaceholder(
      icon: Icons.inventory_2_rounded,
      label: category,
      iconSize: 72,
    );
    if (path == null) return placeholder;

    return Material(
      color: cs.surfaceContainerHighest,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 34, 24, 34),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppUi.cardRadius),
            child: Image.file(
              File(path!),
              cacheWidth:
                  (MediaQuery.sizeOf(context).width *
                          MediaQuery.devicePixelRatioOf(context))
                      .round(),
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, _, _) => placeholder,
            ),
          ),
        ),
      ),
    );
  }
}
