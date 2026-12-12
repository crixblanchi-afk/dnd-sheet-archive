import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../data/sheet_view_preferences.dart';
import '../widgets/sheet_page_physics.dart';
import '../theme/sheet_palette.dart';

class VerticalSections extends StatefulWidget {
  const VerticalSections({
    super.key,
    required this.labels,
    required this.starts,
    required this.estimates,
    required this.itemCount,
    required this.builder,
    required this.compact,
    required this.paged,
    required this.speed,
    required this.hidden,
  });
  final List<String> labels;
  final List<int> starts;
  final List<double> estimates;
  final int itemCount;
  final IndexedWidgetBuilder builder;
  final bool compact, paged;
  final PageSpeed speed;
  final Set<int> hidden;
  @override
  State<VerticalSections> createState() => _VerticalSectionsState();
}

class _VerticalSectionsState extends State<VerticalSections> {
  final _scrollController = ScrollController();
  final _sliverKey = GlobalKey();
  final _activeSection = ValueNotifier<int>(0);
  late final List<GlobalKey> _sectionKeys = List.generate(
    widget.labels.length,
    (_) => GlobalKey(),
  );
  late final List<GlobalKey> _chipKeys = List.generate(
    widget.labels.length,
    (_) => GlobalKey(),
  );
  late final List<double> _sectionOffsets = List<double>.of(widget.estimates);
  bool _jumpingToSection = false;
  double _lastCheckedOffset = double.negativeInfinity;

  double? _mountedSectionOffset(int sectionIndex) {
    var object = _sectionKeys[sectionIndex].currentContext?.findRenderObject();
    while (object != null) {
      final parentData = object.parentData;
      if (parentData is SliverMultiBoxAdaptorParentData) {
        return parentData.layoutOffset;
      }
      object = object.parent;
    }
    return null;
  }

  void _syncMountedSectionOffsets() {
    for (var i = 0; i < _sectionKeys.length; i++) {
      final measured = _mountedSectionOffset(i);
      if (measured != null) _sectionOffsets[i] = measured;
    }
  }

  void _handleScroll() {
    if (_jumpingToSection || !mounted || !_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    if ((offset - _lastCheckedOffset).abs() < 20) return;
    _lastCheckedOffset = offset;
    _syncMountedSectionOffsets();
    final threshold = offset + 32;
    var active = enabled.first;
    for (var i = 0; i < _sectionOffsets.length; i++) {
      if (disabled.contains(i)) continue;
      if (_sectionOffsets[i] <= threshold) {
        active = i;
      } else {
        break;
      }
    }
    if (_activeSection.value != active) {
      _activeSection.value = active;
      final chipContext = _chipKeys[active].currentContext;
      if (chipContext != null) {
        unawaited(
          Scrollable.ensureVisible(
            chipContext,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            alignment: .5,
          ),
        );
      }
    }
  }

  Future<void> _jumpToSection(int index) async {
    if (disabled.contains(index)) return;
    FocusScope.of(context).unfocus();
    if (widget.paged) {
      widget.speed.go(_pages, enabled.indexOf(index));
      return;
    }
    _activeSection.value = index;
    if (!_scrollController.hasClients) return;
    _jumpingToSection = true;
    try {
      final mountedTarget = _sectionKeys[index].currentContext;
      if (mountedTarget != null) {
        await Scrollable.ensureVisible(
          mountedTarget,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: 0,
        );
        _syncMountedSectionOffsets();
        if (_scrollController.hasClients) {
          _lastCheckedOffset = _scrollController.offset;
        }
        return;
      }

      // La sezione non è ancora montata dallo SliverList: ci avviciniamo con
      // la stima (o scorrendo a passi) finché non entra nel cacheExtent, poi
      // allineiamo al pixel con ensureVisible.
      for (var step = 0; step < 16 && mounted; step++) {
        if (!_scrollController.hasClients) return;
        final pos = _scrollController.position;
        final desired = _sectionOffsets[index].clamp(
          pos.minScrollExtent,
          pos.maxScrollExtent,
        );
        _scrollController.jumpTo(desired);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        final ctx = _sectionKeys[index].currentContext;
        if (ctx != null && ctx.mounted) {
          await Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            alignment: 0,
          );
          _syncMountedSectionOffsets();
          if (_scrollController.hasClients) {
            _lastCheckedOffset = _scrollController.offset;
          }
          return;
        }
        // Se la stima era troppo corta/lunga rispetto al contenuto reale,
        // guardiamo gli indici attualmente montati nello SliverList per
        // procedere nella direzione esatta.
        final targetItem = widget.starts[index];
        final sliver = _sliverKey.currentContext?.findRenderObject();
        if (sliver is RenderSliverMultiBoxAdaptor &&
            sliver.firstChild != null &&
            sliver.lastChild != null) {
          final firstIdx = sliver.indexOf(sliver.firstChild!);
          final lastIdx = sliver.indexOf(sliver.lastChild!);
          if (lastIdx < targetItem) {
            _sectionOffsets[index] =
                (_scrollController.offset + pos.viewportDimension * .9).clamp(
                  pos.minScrollExtent,
                  pos.maxScrollExtent,
                );
          } else if (firstIdx > targetItem) {
            _sectionOffsets[index] =
                (_scrollController.offset - pos.viewportDimension * .9).clamp(
                  pos.minScrollExtent,
                  pos.maxScrollExtent,
                );
          } else {
            break;
          }
        } else {
          break;
        }
      }
    } finally {
      _jumpingToSection = false;
    }
  }

  Set<int> get disabled => widget.hidden;
  List<int> get enabled => [
    for (var i = 0; i < widget.labels.length; i++)
      if (!disabled.contains(i)) i,
  ];
  late PageController _pages;
  @override
  void initState() {
    super.initState();
    _activeSection.value = enabled.first;
    _pages = PageController(keepPage: false);
    _scrollController.addListener(_handleScroll);
  }

  void _toggle(int index) {
    if (enabled.length == 1 && !disabled.contains(index)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lascia attiva almeno una sezione.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      if (!disabled.add(index)) disabled.remove(index);
      final remaining = enabled;
      if (disabled.contains(_activeSection.value)) {
        _activeSection.value = remaining.firstWhere(
          (i) => i > index,
          orElse: () => remaining.last,
        );
      }
      if (widget.paged) {
        _pages.dispose();
        _pages = PageController(
          initialPage: remaining.indexOf(_activeSection.value),
          keepPage: false,
        );
      }
    });
    if (!widget.paged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _jumpToSection(_activeSection.value);
      });
    }
  }

  void _pageChanged(int section) {
    FocusScope.of(context).unfocus();
    _activeSection.value = section;
    final chip = _chipKeys[section].currentContext;
    if (chip != null) Scrollable.ensureVisible(chip, alignment: .5);
  }

  Widget _list(int? section) {
    final start = section == null ? 0 : widget.starts[section];
    final end = section == null || section == widget.starts.length - 1
        ? widget.itemCount
        : widget.starts[section + 1];
    return CustomScrollView(
      key: section == null ? null : PageStorageKey('vertical-$section'),
      controller: section == null ? _scrollController : null,
      primary: false,
      cacheExtent: 450,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _ToolbarInset(widget.compact ? 42 : 74),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(10, 4, 10, widget.compact ? 16 : 86),
          sliver: SliverList.builder(
            key: section == null ? _sliverKey : null,
            itemCount: end - start,
            addAutomaticKeepAlives: false,
            itemBuilder: (context, i) {
              final index = start + i;
              final group = widget.starts.lastIndexWhere((s) => s <= index);
              if (disabled.contains(group)) return const SizedBox.shrink();
              final item = widget.builder(context, index);
              return section == null && index == widget.starts[group]
                  ? KeyedSubtree(key: _sectionKeys[group], child: item)
                  : item;
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = enabled;
    return ColoredBox(
      color: SheetPalette.of(context).paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.paged)
            ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  ...ScrollConfiguration.of(context).dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: PageView.builder(
                pageSnapping: false,
                physics: SheetPagePhysics(() => widget.speed),
                key: ObjectKey(_pages),
                controller: _pages,
                itemCount: visible.length,
                onPageChanged: (i) => _pageChanged(visible[i]),
                itemBuilder: (_, i) => _list(visible[i]),
              ),
            )
          else
            _list(null),
          if (!widget.compact)
            Positioned(
              top: 42,
              left: 0,
              right: 0,
              child: RepaintBoundary(
                child: _SectionNavBar(
                  labels: widget.labels,
                  chipKeys: _chipKeys,
                  activeSection: _activeSection,
                  onSelect: _jumpToSection,
                  disabled: disabled,
                  toggle: _toggle,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pages.dispose();
    _activeSection.dispose();
    super.dispose();
  }
}

class _SectionNavBar extends StatelessWidget {
  const _SectionNavBar({
    required this.labels,
    required this.disabled,
    required this.toggle,
    required this.chipKeys,
    required this.activeSection,
    required this.onSelect,
  });

  final Set<int> disabled;
  final ValueChanged<int> toggle;
  final List<String> labels;
  final List<GlobalKey> chipKeys;
  final ValueListenable<int> activeSection;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = SheetPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.paper,
        border: Border(
          top: BorderSide(color: palette.ink.withValues(alpha: .16)),
          bottom: BorderSide(color: palette.ink.withValues(alpha: .32)),
        ),
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: activeSection,
        builder: (context, selectedIndex, _) => SizedBox(
          height: 32,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                for (var i = 0; i < labels.length; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  GestureDetector(
                    key: chipKeys[i],
                    onLongPress: () => toggle(i),
                    onTap: () => disabled.contains(i) ? toggle(i) : onSelect(i),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: i == selectedIndex ? palette.ink : palette.paper,
                        shape: BeveledRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                          side: BorderSide(
                            color: palette.ink.withValues(
                              alpha: i == selectedIndex ? 1 : .42,
                            ),
                            width: i == selectedIndex ? 1.3 : 1,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Text(
                          labels[i],
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontFamily: 'RobotoSlab',
                                decoration: disabled.contains(i)
                                    ? TextDecoration.lineThrough
                                    : null,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: i == selectedIndex
                                    ? palette.paper
                                    : palette.ink,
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
      ),
    );
  }
}

class _ToolbarInset extends SliverPersistentHeaderDelegate {
  const _ToolbarInset(this.height);
  final double height;
  @override
  double get maxExtent => height;
  @override
  double get minExtent => height;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => const SizedBox.expand();
  @override
  bool shouldRebuild(_ToolbarInset oldDelegate) => oldDelegate.height != height;
}
