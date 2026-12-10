import 'dart:async';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/card_expansion_page_route.dart';
import '../../utils/display_format_helper.dart';
import '../templates/template_detail_screen.dart';

/// A compact, single-line horizontal crawler (ticker) for formatted text.
///
/// If the text fits comfortably within allotted bounds, it remains static with zero timers.
/// If the text overflows and [autoCrawl] is true, it smoothly auto-crawls back and forth with end pauses.
/// If [autoCrawl] is false, it allows manual horizontal scrolling without automatic crawling.
class CrawlerText extends StatefulWidget {
  /// The string content to render inside the ticker.
  final String text;

  /// The text styling applied to [text].
  final TextStyle? style;

  /// How long the animation pauses at each end of the scroll boundary.
  final Duration pauseDuration;

  /// Whether to animate auto-crawling back and forth when text overflows.
  final bool autoCrawl;

  /// Creates a [CrawlerText] ticker widget.
  const CrawlerText({
    super.key,
    required this.text,
    this.style,
    this.pauseDuration = const Duration(seconds: 1),
    this.autoCrawl = true,
  });

  @override
  State<CrawlerText> createState() => _CrawlerTextState();
}

class _CrawlerTextState extends State<CrawlerText> {
  ScrollController? _scrollController;
  Timer? _crawlTimer;
  bool _disposed = false;
  bool _isCrawling = false;

  @override
  void dispose() {
    _disposed = true;
    _isCrawling = false;
    _crawlTimer?.cancel();
    _crawlTimer = null;
    _scrollController?.dispose();
    _scrollController = null;
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CrawlerText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || !widget.autoCrawl) {
      _stopCrawling();
      if (_scrollController != null && _scrollController!.hasClients) {
        _scrollController!.jumpTo(0);
      }
    }
  }

  void _stopCrawling({bool resetOffset = false}) {
    _crawlTimer?.cancel();
    _crawlTimer = null;
    _isCrawling = false;
    if (resetOffset && _scrollController != null && _scrollController!.hasClients) {
      _scrollController!.jumpTo(0);
    }
  }

  Future<void> _cancellableDelay(Duration duration) {
    final completer = Completer<void>();
    _crawlTimer?.cancel();
    _crawlTimer = Timer(duration, () {
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  void _startCrawling(double maxScroll) {
    if (_disposed || !mounted || _isCrawling || maxScroll <= 0 || !widget.autoCrawl) return;
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) return;
    _isCrawling = true;

    _crawlTimer?.cancel();
    _crawlTimer = Timer(const Duration(milliseconds: 600), () => _loopCrawl(maxScroll));
  }

  Future<void> _loopCrawl(double maxScroll) async {
    while (mounted && !_disposed && _isCrawling) {
      final controller = _scrollController;
      if (controller == null || !controller.hasClients) break;

      final currentMax = controller.position.maxScrollExtent;
      if (currentMax <= 0) break;

      final duration = Duration(milliseconds: (currentMax * 40).clamp(1500, 8000).toInt());

      // Scroll forward
      await controller.animateTo(
        currentMax,
        duration: duration,
        curve: Curves.linear,
      );

      if (!mounted || _disposed || !_isCrawling) break;

      // Pause at end
      await _cancellableDelay(widget.pauseDuration);
      if (!mounted || _disposed || !_isCrawling) break;

      // Scroll back
      if (controller.hasClients) {
        await controller.animateTo(
          0,
          duration: duration,
          curve: Curves.linear,
        );
      }

      if (!mounted || _disposed || !_isCrawling) break;

      // Pause at start
      await _cancellableDelay(widget.pauseDuration);
    }
  }

  bool _doesTextOverflow(String text, TextStyle? style, double maxWidth) {
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: 0, maxWidth: double.infinity);
    return textPainter.width > maxWidth;
  }

  @override
  Widget build(BuildContext context) {
    PreferencesState? prefs;
    try {
      prefs = context.watch<PreferencesBloc>().state;
    } catch (_) {}
    final effectiveAutoCrawl = widget.autoCrawl && (prefs?.autoScrollHorizontalLists ?? false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final overflows = _doesTextOverflow(widget.text, widget.style, constraints.maxWidth);

        if (!overflows) {
          _stopCrawling();
          return Text(
            widget.text,
            style: widget.style,
            maxLines: 1,
            overflow: TextOverflow.clip,
          );
        }

        _scrollController ??= ScrollController();

        if (effectiveAutoCrawl) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _disposed) return;
            if (_scrollController != null && _scrollController!.hasClients) {
              final maxScroll = _scrollController!.position.maxScrollExtent;
              if (maxScroll > 0 && !_isCrawling) {
                _startCrawling(maxScroll);
              }
            }
          });
        } else {
          _stopCrawling(resetOffset: true);
        }

        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
              PointerDeviceKind.stylus,
            },
          ),
          child: SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Text(
              widget.text,
              style: widget.style,
              maxLines: 1,
            ),
          ),
        );
      },
    );
  }
}

/// The unified compact two-liner log card used across the Logs screen, Template Detail, and Live Preview.
///
/// Features:
/// 1. Left boxed category icon.
/// 2. First row: Title (left), right-aligned formatted log value (right).
/// 3. Second row: Category tags (left), right-aligned log date/time set by user (right).
/// 4. Category accent color styling is applied across background tint, borders, and badges.
class LogCard extends StatelessWidget {
  /// The emoji or icon string representing the log's category.
  final String icon;

  /// The primary title text of the log (either custom log name or template category name).
  final String title;

  /// The formatted display value (e.g. `'80 kg • 12 reps'`).
  final String formattedValue;

  /// The formatted timestamp string displayed on the far right (e.g. `'2:30 PM'`).
  final String timeText;

  /// The category theme color used for background tint, borders, and badge accents.
  final Color? accentColor;

  /// Tags attached to this log entry.
  final List<String> tags;

  /// Optional callback invoked when the user taps anywhere on the card.
  final VoidCallback? onTap;

  /// Number of child logs attached to this parent entry.
  final int childCount;

  /// Optional trailing widget displayed on the far right (e.g. a menu button).
  final Widget? trailing;

  /// Optional leading action widget displayed on the far left before the category icon (e.g. reload button).
  final Widget? leading;

  /// Optional template entity for category navigation.
  final Template? template;

  /// Optional callback invoked when the user taps on the category icon.
  final VoidCallback? onCategoryTap;

  /// Creates a [LogCard] with the given display parameters.
  const LogCard({
    super.key,
    required this.icon,
    required this.title,
    required this.formattedValue,
    required this.timeText,
    this.accentColor,
    this.tags = const [],
    this.onTap,
    this.childCount = 0,
    this.trailing,
    this.leading,
    this.template,
    this.onCategoryTap,
  });

  /// Creates a [LogCard] populated from a [Log] database entity and optional [Template].
  factory LogCard.fromLog({
    Key? key,
    required Log log,
    required Template? template,
    List<Tag>? allTags,
    String? formattedTime,
    VoidCallback? onTap,
    VoidCallback? onCategoryTap,
    Widget? trailing,
    Widget? leading,
    int? childCount,
  }) {
    final hasLogName = log.name != null && log.name!.trim().isNotEmpty;
    final displayName = hasLogName ? log.name!.trim() : (template?.name ?? 'Category');
    final formattedValue = DisplayFormatHelper.formatLogValue(log: log, template: template);
    final accent = template?.colorSeed != null ? Color(template!.colorSeed!) : null;
    final icon = template?.icon ?? '📁';
    final timeStr = formattedTime ?? _defaultFormatTime(log.logTime);
    final effectiveChildCount = childCount ?? log.childCount ?? 0;

    bool isNoTag(String t) {
      final l = t.trim().toLowerCase();
      return l == 'no tag' || l == 'notag';
    }

    // Extract tags from log
    final rawTags = [
      log.tag1,
      log.tag2,
      log.tag3,
      log.tag4,
      log.tag5,
      log.tag6,
      log.tag7,
      log.tag8,
      log.tag9,
      log.tag10,
    ]
        .where((t) => t != null && t.trim().isNotEmpty && !isNoTag(t))
        .cast<String>()
        .toList();

    bool isSpecial(String t) {
      final l = t.trim().toLowerCase();
      return l == 'repetitive' ||
          l == 'imported' ||
          l == '🔁' ||
          l == '⤓' ||
          l == 'file_download_outlined' ||
          l == 'repeat_rounded' ||
          l == 'repeat' ||
          l.contains('imported') ||
          l.contains('repetitive') ||
          l.startsWith('🔁') ||
          l.startsWith('⤓');
    }

    rawTags.sort((a, b) {
      final aSp = isSpecial(a);
      final bSp = isSpecial(b);
      if (aSp && !bSp) return -1;
      if (!aSp && bSp) return 1;
      return 0;
    });

    final List<String> formattedTags;
    if (rawTags.isEmpty) {
      formattedTags = const [];
    } else {
      formattedTags = rawTags.map((name) {
        final lName = name.trim().toLowerCase();
        if (lName == 'imported' || lName == '⤓' || lName == 'file_download_outlined') {
          return 'file_download_outlined';
        }
        if (lName == 'repetitive' || lName == '🔁' || lName == 'repeat_rounded' || lName == 'repeat') {
          return 'repeat_rounded';
        }
        if (allTags != null) {
          final match = allTags.firstWhere(
            (t) => t.name.toLowerCase() == name.toLowerCase(),
            orElse: () => Tag(id: '', templateId: '', name: name),
          );
          if (match.icon != null && match.icon!.isNotEmpty) {
            final trimmedName = match.name.trim();
            final lTrim = trimmedName.toLowerCase();
            if (lTrim == 'imported' || match.icon == 'file_download_outlined' || match.icon == '⤓') {
              return 'file_download_outlined';
            }
            if (lTrim == 'repetitive' || match.icon == 'repeat_rounded' || match.icon == '🔁') {
              return 'repeat_rounded';
            }
            return '${match.icon} $trimmedName';
          }
        }
        return name;
      }).toList();
    }

    return LogCard(
      key: key,
      icon: icon,
      title: displayName,
      formattedValue: formattedValue,
      timeText: timeStr,
      accentColor: accent,
      tags: formattedTags,
      onTap: onTap,
      childCount: effectiveChildCount,
      trailing: trailing,
      leading: leading,
      template: template,
      onCategoryTap: onCategoryTap,
    );
  }

  static String _defaultFormatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final radius = styles?.radiusSmall ?? 14.0;
    final effectiveAccent = accentColor ?? colorScheme.primary;

    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
      color: colorScheme.onSurface,
    );

    final valueStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.bold,
      color: effectiveAccent,
    );

    final effectiveTags = List<String>.from(tags)
      ..removeWhere((t) {
        final l = t.trim().toLowerCase();
        return l == 'no tag' || l == 'notag';
      });
    bool isSpecialTag(String t) {
      final l = t.trim().toLowerCase();
      return l == 'repetitive' ||
          l == 'imported' ||
          l == '🔁' ||
          l == '⤓' ||
          l == 'file_download_outlined' ||
          l == 'repeat_rounded' ||
          l == 'repeat' ||
          l.contains('imported') ||
          l.contains('repetitive') ||
          l.startsWith('🔁') ||
          l.startsWith('⤓');
    }
    effectiveTags.sort((a, b) {
      final aSp = isSpecialTag(a);
      final bSp = isSpecialTag(b);
      if (aSp && !bSp) return -1;
      if (!aSp && bSp) return 1;
      return 0;
    });
    const verticalPadding = 7.0;

    Widget buildGroupBadge() {
      if (childCount <= 0) return const SizedBox.shrink();
      return Container(
        margin: const EdgeInsets.only(right: 4.0),
        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.0),
        decoration: BoxDecoration(
          color: colorScheme.secondaryContainer.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(5.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.layers_rounded,
              size: 11,
              color: colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 2.5),
            Text(
              '$childCount',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ],
        ),
      );
    }

    Widget cardContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: verticalPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 8),
          ],

          // Left: Boxed Category Icon (tappable to open category view)
          Material(
            key: const Key('log_category_icon_button'),
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
              onTap: onCategoryTap ??
                  (template != null
                      ? () {
                          Navigator.of(context).push(
                            CardExpansionPageRoute(
                              child: TemplateDetailScreen(template: template!),
                            ),
                          );
                        }
                      : null),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: effectiveAccent.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
                ),
                child: Center(
                  child: Text(
                    icon,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Middle: Dynamic 2-Row Layout
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final totalWidth = constraints.maxWidth;
                final textPainter = TextPainter(
                  text: TextSpan(text: title, style: titleStyle),
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                )..layout();
                final titleIntrinsicWidth = textPainter.width;

                // Dynamic title width:
                // If title is short, it only takes its intrinsic width, allowing the display log
                // to occupy more than 50% of the row!
                // If title is long, it is capped at ~50% so neither title nor display log is starved.
                final maxTitleCap = (totalWidth - 16.0) * 0.5;
                final double titleWidth;
                if (formattedValue.isEmpty) {
                  titleWidth = totalWidth;
                } else {
                  final cap = maxTitleCap > 24.0 ? maxTitleCap : totalWidth * 0.5;
                  titleWidth = titleIntrinsicWidth > 0
                      ? titleIntrinsicWidth.clamp(20.0, cap)
                      : 0.0;
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // First Row: Dynamic Title (auto-crawler) + Display Log (auto-crawler, >50% if title short)
                    Row(
                      children: [
                        SizedBox(
                          width: titleWidth,
                          child: CrawlerText(
                            text: title,
                            style: titleStyle,
                            autoCrawl: true,
                          ),
                        ),
                        if (formattedValue.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: CrawlerText(
                                text: formattedValue,
                                style: valueStyle,
                                autoCrawl: true,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),

                    // Second Row: Tags on left (with manual scroller if too big), right-aligned date/time
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (effectiveTags.isNotEmpty || childCount > 0)
                          Expanded(
                            child: ScrollConfiguration(
                              behavior: ScrollConfiguration.of(context).copyWith(
                                dragDevices: {
                                  PointerDeviceKind.touch,
                                  PointerDeviceKind.mouse,
                                  PointerDeviceKind.trackpad,
                                  PointerDeviceKind.stylus,
                                },
                              ),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Row(
                                  children: [
                                    if (!effectiveTags.any((t) {
                                      final l = t.trim().toLowerCase();
                                      return l == '⤓' || l == 'imported' || l == 'file_download_outlined' || l.contains('imported') || l.contains('⤓');
                                    }) && childCount > 0)
                                      buildGroupBadge(),
                                    ...effectiveTags.map((t) {
                                    final lTag = t.trim().toLowerCase();
                                    final isImportedTag = lTag == '⤓' ||
                                        lTag == 'imported' ||
                                        lTag == 'file_download_outlined' ||
                                        lTag.contains('imported') ||
                                        lTag.contains('⤓');

                                    final isRepetitiveTag = lTag == '🔁' ||
                                        lTag == 'repetitive' ||
                                        lTag == 'repeat_rounded' ||
                                        lTag == 'repeat' ||
                                        lTag.contains('repetitive') ||
                                        lTag.contains('🔁');

                                    if (isImportedTag) {
                                      return Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            margin: const EdgeInsets.only(right: 4.0),
                                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: effectiveAccent.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Icon(
                                              Icons.file_download_outlined,
                                              size: 11,
                                              color: effectiveAccent,
                                            ),
                                          ),
                                          if (childCount > 0)
                                            buildGroupBadge(),
                                        ],
                                      );
                                    }

                                    if (isRepetitiveTag) {
                                      return Container(
                                        margin: const EdgeInsets.only(right: 4.0),
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: effectiveAccent.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Icon(
                                          Icons.repeat_rounded,
                                          size: 11,
                                          color: effectiveAccent,
                                        ),
                                      );
                                    }

                                    return Container(
                                      margin: const EdgeInsets.only(right: 4.0),
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                      constraints: const BoxConstraints(maxWidth: 120),
                                      decoration: BoxDecoration(
                                        color: effectiveAccent.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: CrawlerText(
                                        text: t,
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          fontSize: 10,
                                          color: effectiveAccent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        autoCrawl: false,
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                        )
                        else
                          const Spacer(),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: (effectiveTags.isNotEmpty || childCount > 0)
                                ? (totalWidth * 0.45)
                                : (totalWidth - 8.0).clamp(0.0, totalWidth),
                          ),
                          child: CrawlerText(
                            text: timeText,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                            autoCrawl: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),

          if (trailing != null) ...[
            const SizedBox(width: 4),
            trailing!,
          ],
        ],
      ),
    );

    return Card(
      elevation: 0,
      color: effectiveAccent.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: effectiveAccent.withValues(alpha: 0.28), width: 1),
      ),
      child: onTap != null
          ? InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: onTap,
              child: cardContent,
            )
          : cardContent,
    );
  }
}

