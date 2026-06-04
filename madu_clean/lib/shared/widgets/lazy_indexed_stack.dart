import 'package:flutter/widgets.dart';

class LazyIndexedStack extends StatefulWidget {
  const LazyIndexedStack({
    super.key,
    required this.index,
    required this.builders,
  });

  final int index;
  final List<WidgetBuilder> builders;

  @override
  State<LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<LazyIndexedStack> {
  late List<Widget?> _children;

  @override
  void initState() {
    super.initState();
    _children = List<Widget?>.filled(widget.builders.length, null);
  }

  @override
  void didUpdateWidget(covariant LazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.builders.length == widget.builders.length) {
      return;
    }

    final nextChildren = List<Widget?>.filled(widget.builders.length, null);
    for (var index = 0;
        index < _children.length && index < nextChildren.length;
        index++) {
      nextChildren[index] = _children[index];
    }
    _children = nextChildren;
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = widget.index.clamp(0, widget.builders.length - 1);
    _children[activeIndex] ??= KeyedSubtree(
      key: ValueKey<int>(activeIndex),
      child: widget.builders[activeIndex](context),
    );

    return IndexedStack(
      index: activeIndex,
      children: [
        for (final child in _children) child ?? const SizedBox.shrink(),
      ],
    );
  }
}
