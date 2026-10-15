import 'dart:async';
import 'package:flutter/material.dart';
import '../../database/database.dart';
import '../../theme/app_theme.dart';
import '../../utils/display_format_helper.dart';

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

  void _stopCrawling() {
    _crawlTimer?.cancel();
    _crawlTimer = null;
    _isCrawling = false;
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

        if (widget.autoCrawl) {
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
          _stopCrawling();
        }

        return SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Text(
            widget.text,
            style: widget.style,
            maxLines: 1,
          ),
        );
      },
    );
  }
}

/// The unified single-line compact log card used across the Logs screen and Template Live Preview.
///
/// Features:
/// 1. Compact 1-line layout with boxed category icon, log title, formatted value badge, and time.
/// 2. If log value or log title fits comfortably, they remain compact and do not stretch.
/// 3. If either log title or log value overflows allotted space, it smoothly crawls (`CrawlerText`).
/// 4. Date/time is always pinned to the far right.
/// 5. Category accent color styling is applied across the card background and borders.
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
  final Color accentColor;

  /// Optional callback invoked when the user taps anywhere on the card.
  final VoidCallback? onTap;

  /// Creates a [LogCard] with the given display parameters.
  const LogCard({
    super.key,
    required this.icon,
    required this.title,
    required this.formattedValue,
    required this.timeText,
    required this.accentColor,
    this.onTap,
  });

  /// Creates a [LogCard] populated from a [Log] database entity and optional [Template].
  factory LogCard.fromLog({
    Key? key,
    required Log log,
    required Template? template,
    String? formattedTime,
    VoidCallback? onTap,
  }) {
    final hasLogName = log.name != null && log.name!.trim().isNotEmpty;
    final displayName = hasLogName ? log.name!.trim() : (template?.name ?? 'Category');
    final formattedValue = DisplayFormatHelper.formatLogValue(log: log, template: template);
    final accent = template?.colorSeed != null ? Color(template!.colorSeed!) : const Color(0xFF2196F3);
    final icon = template?.icon ?? '📁';
    final timeStr = formattedTime ?? _defaultFormatTime(log.logTime);

    return LogCard(
      key: key,
      icon: icon,
      title: displayName,
      formattedValue: formattedValue,
      timeText: timeStr,
      accentColor: accent,
      onTap: onTap,
    );
  }

  static String _defaultFormatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  Widget _buildValueBadge(
    BuildContext context,
    String text,
    TextStyle? style,
    Color accentColor,
  ) {
    final styles = Theme.of(context).extension<AppStyles>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
        border: Border.all(color: accentColor.withValues(alpha: 0.35), width: 1),
      ),
      child: CrawlerText(
        text: text,
        style: style,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final radius = styles?.radiusSmall ?? 14.0;

    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
      color: colorScheme.onSurface,
    );

    final valueStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.bold,
      color: accentColor,
    );

    Widget cardContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Boxed Category Icon
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 10.0),
            ),
            child: Center(
              child: Text(
                icon,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Middle Columns: Uniform Title Column & Format Display Column
          if (formattedValue.isEmpty) ...[
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: CrawlerText(
                  text: title,
                  style: titleStyle,
                  autoCrawl: false,
                ),
              ),
            ),
          ] else ...[
            // Column 1: Title (Uniformly bounded flex: 3)
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerLeft,
                child: CrawlerText(
                  text: title,
                  style: titleStyle,
                  autoCrawl: false,
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Column 2: Log Format Display (Uniformly aligned flex: 4)
            Expanded(
              flex: 4,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildValueBadge(
                  context,
                  formattedValue,
                  valueStyle,
                  accentColor,
                ),
              ),
            ),
          ],
          const SizedBox(width: 8),

          // Right: Date/Time (always pinned to the far right)
          Text(
            timeText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
            maxLines: 1,
          ),
        ],
      ),
    );

    return Card(
      elevation: 0,
      color: accentColor.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: accentColor.withValues(alpha: 0.28), width: 1),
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

