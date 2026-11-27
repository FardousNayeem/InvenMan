/// Photo thumbnails. [AppImageThumb] is one file image with a broken-file
/// placeholder; [AppImageStrip] is a row of them for item photos and
/// installment documents, in details screens and in forms.
library;

import 'dart:io';

import 'package:flutter/material.dart';

import 'package:invenman/components/common/media/image_viewer.dart';
import 'package:invenman/theme/app_ui.dart';

class AppImageThumb extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;

  /// Decode width in physical pixels. Defaults to the laid-out width (or the
  /// screen width when [width] is null) times the device pixel ratio.
  final int? cacheWidth;
  final String? semanticLabel;

  const AppImageThumb({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = AppUi.controlRadius,
    this.cacheWidth,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final logicalWidth = width ?? MediaQuery.sizeOf(context).width;
    final decodeWidth =
        cacheWidth ??
        (logicalWidth * MediaQuery.devicePixelRatioOf(context)).round();

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        color: cs.surfaceContainerHighest,
        child: Image.file(
          File(path),
          width: width,
          height: height,
          fit: fit,
          cacheWidth: decodeWidth,
          semanticLabel: semanticLabel,
          errorBuilder: (_, _, _) => Center(
            child: Icon(
              Icons.broken_image_outlined,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class AppImageStrip extends StatelessWidget {
  final List<String> paths;
  final double size;

  /// Called with the tapped index. Defaults to opening [showImageViewer].
  final ValueChanged<int>? onTap;

  /// Highlights one thumbnail, for a hero image picker.
  final int? selectedIndex;

  /// Shows a remove button on every thumbnail when set.
  final ValueChanged<String>? onRemove;

  /// Shows an add tile at the end when set.
  final VoidCallback? onAdd;

  /// Shows a spinner on the add tile and disables add and remove.
  final bool busy;

  /// Adds "2 of 5" to the add tile and disables it once reached.
  final int? maxCount;
  final String addLabel;

  /// Shown instead of the strip when [paths] is empty and there is no add tile.
  final String? emptyText;
  final String? viewerTitle;

  /// Wraps onto new lines instead of scrolling sideways.
  final bool wrap;

  const AppImageStrip({
    super.key,
    required this.paths,
    this.size = 92,
    this.onTap,
    this.selectedIndex,
    this.onRemove,
    this.onAdd,
    this.busy = false,
    this.maxCount,
    this.addLabel = 'Add photo',
    this.emptyText,
    this.viewerTitle,
    this.wrap = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (paths.isEmpty && onAdd == null) {
      return Text(
        emptyText ?? 'No photos.',
        style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
      );
    }

    final tiles = <Widget>[
      for (var i = 0; i < paths.length; i++) _thumb(context, i),
      if (onAdd != null) _addTile(context),
    ];

    if (wrap) {
      return Wrap(
        spacing: AppUi.tileGap,
        runSpacing: AppUi.tileGap,
        children: tiles,
      );
    }

    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tiles.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppUi.tileGap),
        itemBuilder: (_, index) => tiles[index],
      ),
    );
  }

  Widget _thumb(BuildContext context, int index) {
    final cs = Theme.of(context).colorScheme;
    final path = paths[index];
    final selected = selectedIndex == index;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppUi.controlRadius),
              onTap: () {
                if (onTap != null) {
                  onTap!(index);
                } else {
                  showImageViewer(
                    context,
                    paths: paths,
                    initialIndex: index,
                    title: viewerTitle,
                  );
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppUi.controlRadius),
                  border: Border.all(
                    color: selected ? cs.primary : cs.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: AppImageThumb(
                  path: path,
                  width: size,
                  height: size,
                  radius: AppUi.controlRadius - 1,
                  cacheWidth: (size * dpr).round(),
                  semanticLabel: 'Photo ${index + 1}',
                ),
              ),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 4,
              right: 4,
              child: Material(
                color: Colors.black.withValues(alpha: 0.65),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: busy ? null : () => onRemove!(path),
                  child: const Tooltip(
                    message: 'Remove photo',
                    child: Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _addTile(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final full = maxCount != null && paths.length >= maxCount!;
    final enabled = !busy && !full;
    final color = enabled ? cs.primary : cs.onSurfaceVariant;

    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUi.controlRadius),
          side: BorderSide(color: cs.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUi.controlRadius),
          onTap: enabled ? onAdd : null,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(Icons.add_photo_alternate_outlined, color: color),
                const SizedBox(height: 6),
                Text(
                  full ? 'Limit reached' : addLabel,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                if (maxCount != null)
                  Text(
                    '${paths.length} of $maxCount',
                    style: AppUi.figure(
                      TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
