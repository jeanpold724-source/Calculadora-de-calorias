import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';

/// Tarjeta seleccionable estilo Cal AI con ícono circular y radio indicador.
class CalAiChoiceCard extends StatelessWidget {
  const CalAiChoiceCard({
    super.key,
    required this.selected,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.leading,
  });

  final bool selected;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? colors.inkPrimary : colors.borderSubtle,
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: leading,
              ),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.inkPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.inkSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? colors.inkPrimary : Colors.transparent,
                border: Border.all(
                  color: selected ? colors.inkPrimary : colors.borderSubtle,
                  width: 1.8,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.ctaForeground,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Ícono de puntos estilo Cal AI para representar niveles de actividad.
class ActivityDotsGlyph extends StatelessWidget {
  const ActivityDotsGlyph({super.key, required this.dotCount});

  final int dotCount;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.inkPrimary;
    if (dotCount <= 1) {
      return Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
    }
    if (dotCount == 2) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dot(color),
          const SizedBox(width: 4),
          _dot(color),
        ],
      );
    }
    if (dotCount == 3) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dot(color),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(color),
              const SizedBox(width: 4),
              _dot(color),
            ],
          ),
        ],
      );
    }
    final columns = dotCount >= 6 ? 2 : 2;
    return SizedBox(
      width: 20,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 4,
        runSpacing: 3,
        children: List.generate(
          math.min(dotCount, columns * 3),
          (_) => _dot(color, size: 4.5),
        ),
      ),
    );
  }

  Widget _dot(Color color, {double size = 5.5}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Selector de unidades en píldora (ej. `lbs | kg` o `ft, in | cm`).
class CalAiUnitSwitch extends StatelessWidget {
  const CalAiUnitSwitch({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.isRightSelected,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final bool isRightSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _UnitPill(
            label: leftLabel,
            selected: !isRightSelected,
            onTap: () => onChanged(false),
          ),
          _UnitPill(
            label: rightLabel,
            selected: isRightSelected,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _UnitPill extends StatelessWidget {
  const _UnitPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? colors.inkPrimary : colors.inkSecondary,
          ),
        ),
      ),
    );
  }
}

/// Rueda vertical interactiva estilo Cal AI para edad o altura.
class CalAiWheelPicker extends StatefulWidget {
  const CalAiWheelPicker({
    super.key,
    required this.itemCount,
    required this.initialIndex,
    required this.labelBuilder,
    required this.onSelectedItemChanged,
    this.height = 280,
    this.pillWidth = 170,
  });

  final int itemCount;
  final int initialIndex;
  final String Function(int index) labelBuilder;
  final ValueChanged<int> onSelectedItemChanged;
  final double height;
  final double pillWidth;

  @override
  State<CalAiWheelPicker> createState() => _CalAiWheelPickerState();
}

class _CalAiWheelPickerState extends State<CalAiWheelPicker> {
  static const double _itemExtent = 54;
  late FixedExtentScrollController _controller;
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex.clamp(0, widget.itemCount - 1);
    _controller = FixedExtentScrollController(initialItem: _selectedIndex);
  }

  @override
  void didUpdateWidget(covariant CalAiWheelPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemCount != widget.itemCount ||
        (oldWidget.initialIndex != widget.initialIndex &&
            !_controller.position.isScrollingNotifier.value)) {
      final clamped = widget.initialIndex.clamp(0, widget.itemCount - 1);
      if (clamped != _selectedIndex) {
        _selectedIndex = clamped;
        _controller.jumpToItem(clamped);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      height: widget.height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: widget.pillWidth,
            height: _itemExtent,
            decoration: BoxDecoration(
              color: colors.pickerHighlight,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: _controller,
            itemExtent: _itemExtent,
            physics: const FixedExtentScrollPhysics(),
            perspective: 0.0005,
            diameterRatio: 2.2,
            onSelectedItemChanged: (index) {
              if (_selectedIndex != index) {
                HapticFeedback.selectionClick();
                setState(() => _selectedIndex = index);
                widget.onSelectedItemChanged(index);
              }
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: widget.itemCount,
              builder: (context, index) {
                final distance = (index - _selectedIndex).abs();
                final isSelected = distance == 0;
                final opacity = switch (distance) {
                  0 => 1.0,
                  1 => 0.5,
                  2 => 0.25,
                  _ => 0.12,
                };

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _controller.animateToItem(
                      index,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  child: Center(
                    child: Opacity(
                      opacity: opacity,
                      child: Text(
                        widget.labelBuilder(index),
                        style: TextStyle(
                          fontSize: isSelected ? 21 : 18,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: colors.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Regla deslizante horizontal estilo Cal AI para peso actual / peso objetivo.
class CalAiWeightRuler extends StatefulWidget {
  const CalAiWeightRuler({
    super.key,
    required this.valueKg,
    required this.onChangedKg,
    required this.caption,
    this.minKg = 30.0,
    this.maxKg = 220.0,
    this.showUnitSwitch = true,
  });

  final double valueKg;
  final ValueChanged<double> onChangedKg;
  final String caption;
  final double minKg;
  final double maxKg;
  final bool showUnitSwitch;

  @override
  State<CalAiWeightRuler> createState() => _CalAiWeightRulerState();
}

class _CalAiWeightRulerState extends State<CalAiWeightRuler> {
  static const double _kgToLbs = 2.2046226218;
  static const double _tickWidth = 10.0;

  bool _useKg = true;
  late ScrollController _scrollController;
  bool _programmaticScroll = false;
  double _displayValue = 70.0;

  double get _minDisplay =>
      _useKg ? widget.minKg : _roundOneDecimal(widget.minKg * _kgToLbs);

  double get _maxDisplay =>
      _useKg ? widget.maxKg : _roundOneDecimal(widget.maxKg * _kgToLbs);

  int get _totalTicks => ((_maxDisplay - _minDisplay) * 10).round();

  double _roundOneDecimal(double v) => (v * 10).round() / 10.0;

  double _offsetForValue(double displayVal) {
    final ticks = ((displayVal - _minDisplay) * 10).clamp(
      0.0,
      _totalTicks.toDouble(),
    );
    return ticks * _tickWidth;
  }

  @override
  void initState() {
    super.initState();
    _displayValue = _roundOneDecimal(
      widget.valueKg.clamp(widget.minKg, widget.maxKg),
    );
    _scrollController = ScrollController(
      initialScrollOffset: _offsetForValue(_displayValue),
    );
  }

  @override
  void didUpdateWidget(covariant CalAiWeightRuler oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incomingDisplay = _useKg
        ? _roundOneDecimal(widget.valueKg.clamp(widget.minKg, widget.maxKg))
        : _roundOneDecimal(
            (widget.valueKg * _kgToLbs).clamp(_minDisplay, _maxDisplay),
          );
    if ((incomingDisplay - _displayValue).abs() >= 0.1 &&
        !_scrollController.position.isScrollingNotifier.value) {
      _displayValue = incomingDisplay;
      _jumpToCurrentValue();
    }
  }

  void _jumpToCurrentValue() {
    if (!_scrollController.hasClients) return;
    _programmaticScroll = true;
    _scrollController.jumpTo(_offsetForValue(_displayValue));
    _programmaticScroll = false;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleUnit(bool useKg) {
    if (_useKg == useKg) return;
    final currentKg = _useKg ? _displayValue : (_displayValue / _kgToLbs);
    setState(() {
      _useKg = useKg;
      _displayValue = _useKg
          ? _roundOneDecimal(currentKg.clamp(widget.minKg, widget.maxKg))
          : _roundOneDecimal(
              (currentKg * _kgToLbs).clamp(_minDisplay, _maxDisplay),
            );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToCurrentValue());
  }

  void _nudgeBy(double deltaDisplay) {
    final next = _roundOneDecimal(
      (_displayValue + deltaDisplay).clamp(_minDisplay, _maxDisplay),
    );
    if (next == _displayValue) return;
    HapticFeedback.selectionClick();
    setState(() => _displayValue = next);
    final nextKg = _useKg ? next : _roundOneDecimal(next / _kgToLbs);
    widget.onChangedKg(nextKg.clamp(widget.minKg, widget.maxKg));
    if (_scrollController.hasClients) {
      _programmaticScroll = true;
      _scrollController
          .animateTo(
            _offsetForValue(next),
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
          )
          .whenComplete(() => _programmaticScroll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showUnitSwitch) ...[
          CalAiUnitSwitch(
            leftLabel: 'lbs',
            rightLabel: 'kg',
            isRightSelected: _useKg,
            onChanged: _toggleUnit,
          ),
          const SizedBox(height: 28),
        ],
        Text(
          widget.caption,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: colors.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _NudgeButton(
              icon: Icons.remove_rounded,
              onTap: () => _nudgeBy(-0.5),
            ),
            const SizedBox(width: 16),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: _displayValue.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: colors.inkPrimary,
                    ),
                  ),
                  TextSpan(
                    text: _useKg ? ' kg' : ' lbs',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: colors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            _NudgeButton(
              icon: Icons.add_rounded,
              onTap: () => _nudgeBy(0.5),
            ),
          ],
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 92,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final halfWidth = constraints.maxWidth / 2;
              return Stack(
                alignment: Alignment.center,
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (_programmaticScroll) return false;
                      if (notification is ScrollUpdateNotification) {
                        final tickIndex = (_scrollController.offset / _tickWidth)
                            .round()
                            .clamp(0, _totalTicks);
                        final nextDisplay = _roundOneDecimal(
                          _minDisplay + (tickIndex / 10.0),
                        );
                        if (nextDisplay != _displayValue) {
                          HapticFeedback.selectionClick();
                          setState(() => _displayValue = nextDisplay);
                          final kg = _useKg
                              ? nextDisplay
                              : _roundOneDecimal(nextDisplay / _kgToLbs);
                          widget.onChangedKg(
                            kg.clamp(widget.minKg, widget.maxKg),
                          );
                        }
                      } else if (notification is ScrollEndNotification) {
                        final targetOffset = _offsetForValue(_displayValue);
                        if ((_scrollController.offset - targetOffset).abs() >
                            1.0) {
                          Future.microtask(() {
                            if (!mounted || !_scrollController.hasClients) {
                              return;
                            }
                            _programmaticScroll = true;
                            _scrollController
                                .animateTo(
                                  targetOffset,
                                  duration: const Duration(milliseconds: 120),
                                  curve: Curves.easeOut,
                                )
                                .whenComplete(() => _programmaticScroll = false);
                          });
                        }
                      }
                      return false;
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: halfWidth),
                      itemExtent: _tickWidth,
                      itemCount: _totalTicks + 1,
                      itemBuilder: (context, index) {
                        final isMajor = index % 10 == 0;
                        final isHalf = index % 5 == 0;
                        final double tickHeight = isMajor
                            ? 44
                            : isHalf
                                ? 28
                                : 18;
                        final double tickThickness = isMajor ? 2.0 : 1.2;
                        final Color tickColor = isMajor
                            ? colors.inkPrimary
                            : isHalf
                                ? colors.inkSecondary
                                : colors.borderSubtle;

                        return Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: tickThickness,
                            height: tickHeight,
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: tickColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  IgnorePointer(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 2.8,
                        height: 68,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: colors.inkPrimary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NudgeButton extends StatelessWidget {
  const _NudgeButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: colors.inkPrimary),
      ),
    );
  }
}
