import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:invenman/theme/app_ui.dart';

/// Author signature pinned to the bottom of the drawer: a monogram, the
/// name, and a quiet "View on GitHub" line. Opens the GitHub profile.
class GithubLink extends StatefulWidget {
  const GithubLink({super.key});

  static final Uri url = Uri.https('github.com', '/FardousNayeem');
  static const String authorName = 'Fardous Nayeem';
  static const String semanticLabel = 'Fardous Nayeem on GitHub';

  @override
  State<GithubLink> createState() => _GithubLinkState();
}

class _GithubLinkState extends State<GithubLink> {
  bool _active = false;

  void _setActive(bool value) {
    if (_active != value) setState(() => _active = value);
  }

  Future<void> _open() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    bool opened;
    try {
      opened = await launchUrl(
        GithubLink.url,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('Could not open the browser.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    const duration = Duration(milliseconds: 160);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
      child: Semantics(
        link: true,
        label: GithubLink.semanticLabel,
        excludeSemantics: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => _setActive(true),
          onExit: (_) => _setActive(false),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _open,
              onHighlightChanged: _setActive,
              borderRadius: BorderRadius.circular(AppUi.innerRadius),
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _active ? cs.surfaceContainerHigh : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppUi.innerRadius),
                  border: Border.all(
                    color: _active
                        ? cs.primary.withValues(alpha: 0.4)
                        : cs.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    _Monogram(color: cs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            GithubLink.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'View on GitHub',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: _active ? cs.primary : cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // The arrow nudges toward the link on hover or press.
                    AnimatedSlide(
                      duration: reduceMotion ? Duration.zero : duration,
                      curve: Curves.easeOut,
                      offset: _active ? const Offset(0.18, -0.18) : Offset.zero,
                      child: Icon(
                        Icons.arrow_outward_rounded,
                        size: 18,
                        color: _active ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Monogram extends StatelessWidget {
  final Color color;

  const _Monogram({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
      ),
      child: Text(
        'FN',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: color,
        ),
      ),
    );
  }
}
