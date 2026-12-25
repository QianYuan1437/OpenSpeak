import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fade each edge only while there is more content in that direction.
class ScrollFade extends StatefulWidget {
  const ScrollFade({super.key, required this.child});
  final Widget child;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

class _ScrollFadeState extends State<ScrollFade> {
  double _top = 0;
  double _bottom = 0;

  bool _update(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    final limit = math.min(22.0, metrics.viewportDimension / 2);
    final top = math.min(metrics.extentBefore, limit);
    final bottom = math.min(metrics.extentAfter, limit);
    if (top != _top || bottom != _bottom) {
      setState(() {
        _top = top;
        _bottom = bottom;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _update(n.metrics, n.depth),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _update(n.metrics, n.depth),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) {
            final height = math.max(1.0, rect.height);
            return LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _top > 0 ? Colors.transparent : Colors.black,
                Colors.black,
                Colors.black,
                _bottom > 0 ? Colors.transparent : Colors.black,
              ],
              stops: [0, math.min(.5, _top / height), 1 - math.min(.5, _bottom / height), 1],
            ).createShader(rect);
          },
          child: widget.child,
        ),
      ),
    );
  }
}
