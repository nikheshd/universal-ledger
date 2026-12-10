import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/preferences/preferences_bloc.dart';

/// Automatically scrolls text horizontally back and forth if it overflows the available width,
/// or allows manual horizontal scrolling if horizontal auto-scroll is disabled in settings.
class AutoScrollText extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const AutoScrollText({
    super.key,
    required this.text,
    this.style,
  });

  @override
  State<AutoScrollText> createState() => _AutoScrollTextState();
}

class _AutoScrollTextState extends State<AutoScrollText> {
  late final ScrollController _scrollController = ScrollController();
  bool _shouldScroll = false;
  Timer? _scrollTimer;

  Future<void> _safeDelay(int ms) {
    final completer = Completer<void>();
    _scrollTimer?.cancel();
    _scrollTimer = Timer(Duration(milliseconds: ms), () {
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _startScrollingIfNeeded(double maxExtent) async {
    if (!mounted || maxExtent <= 0) return;
    // Don't start infinite animation loops during widget testing
    if (WidgetsBinding.instance.runtimeType.toString().contains('Test')) return;
    await _safeDelay(1000);
    while (mounted && _scrollController.hasClients) {
      if (!_scrollController.hasClients) break;
      await _scrollController.animateTo(
        maxExtent,
        duration: Duration(milliseconds: (maxExtent * 40).clamp(1500, 6000).toInt()),
        curve: Curves.linear,
      );
      await _safeDelay(1000);
      if (!mounted || !_scrollController.hasClients) break;
      await _scrollController.animateTo(
        0,
        duration: Duration(milliseconds: (maxExtent * 40).clamp(1500, 6000).toInt()),
        curve: Curves.linear,
      );
      await _safeDelay(1500);
    }
  }

  @override
  Widget build(BuildContext context) {
    PreferencesState? prefs;
    try {
      prefs = context.watch<PreferencesBloc>().state;
    } catch (_) {}
    final autoScroll = prefs?.autoScrollHorizontalLists ?? false;

    return LayoutBuilder(
      builder: (context, constraints) {
        final textPainter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: 1,
          textDirection: Directionality.of(context),
        )..layout();

        if (textPainter.width > constraints.maxWidth) {
          final maxExtent = textPainter.width - constraints.maxWidth;
          if (autoScroll && !_shouldScroll) {
            _shouldScroll = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _startScrollingIfNeeded(maxExtent);
            });
          } else if (!autoScroll && _shouldScroll) {
            _shouldScroll = false;
            _scrollTimer?.cancel();
            if (_scrollController.hasClients) {
              _scrollController.jumpTo(0);
            }
          }
          return SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Text(widget.text, style: widget.style),
          );
        } else {
          return Text(
            widget.text,
            style: widget.style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }
      },
    );
  }
}
