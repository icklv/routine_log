import 'dart:math' as math;

import 'package:flutter/material.dart';

// ───────────────────────── 일주일 약통 ─────────────────────────

// 약통 한 칸에 들어갈 내용
class PillDay {
  final String name; // 일, 월, 화 ...
  final String? badge; // 왼쪽 위 작은 글씨 (오늘, 미확인 등)
  final bool isToday;
  final bool done; // 그날 약을 다 먹었는지
  final List<bool> pills; // 알약마다 true = 사라짐, false = 남아 있음

  const PillDay({
    required this.name,
    required this.isToday,
    required this.done,
    required this.pills,
    this.badge,
  });

  int get takenCount => pills.where((t) => t).length;
}

// 약통 색 (테마의 포인트 색 하나로 전부 만듦)
class _BoxColors {
  final Color point;
  final Color text;
  const _BoxColors(this.point, this.text);

  Color light(double t) => Color.lerp(point, Colors.white, t)!;
  Color deep(double t) => Color.lerp(point, text, t)!;
}

class PillBox extends StatelessWidget {
  final List<PillDay> days; // 일요일부터 7개
  final Color point;
  final Color text;
  final VoidCallback? onTakeToday; // 오늘 칸을 눌렀을 때 (먹었어요 기록)
  final VoidCallback? onHoldToday; // 오늘 칸을 꾹 눌렀을 때 (다른 기록 고르기)

  const PillBox({
    super.key,
    required this.days,
    required this.point,
    required this.text,
    this.onTakeToday,
    this.onHoldToday,
  });

  @override
  Widget build(BuildContext context) {
    final c = _BoxColors(point, text);

    Widget cell(int i) => Expanded(
      child: _PillCell(
        key: ValueKey('pill_$i'),
        day: days[i],
        colors: c,
        onTake: days[i].isToday ? onTakeToday : null,
        onHold: days[i].isToday ? onHoldToday : null,
      ),
    );

    return Center(
      child: Container(
        width: 280, // 약통 크기는 여기서 조절
        padding: const EdgeInsets.fromLTRB(11, 16, 11, 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.light(0.62), c.light(0.25)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: c.deep(0.3).withValues(alpha: 0.35),
              blurRadius: 24,
              spreadRadius: -8,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < 6; i += 2) ...[
              Row(children: [cell(i), const SizedBox(width: 8), cell(i + 1)]),
              const SizedBox(height: 13),
            ],
            Row(children: [cell(6)]),
          ],
        ),
      ),
    );
  }
}

class _PillCell extends StatefulWidget {
  final PillDay day;
  final _BoxColors colors;
  final VoidCallback? onTake;
  final VoidCallback? onHold;

  const _PillCell({
    super.key,
    required this.day,
    required this.colors,
    this.onTake,
    this.onHold,
  });

  @override
  State<_PillCell> createState() => _PillCellState();
}

class _PillCellState extends State<_PillCell> {
  static const double _height = 70; // 한 칸 높이
  bool _flipped = false; // 눌러서 뚜껑을 반대로 돌려놓은 상태
  int _turn = 0;

  // 다 먹은 날은 열려 있고, 아니면 닫혀 있음
  bool get _open => widget.day.done != _flipped;

  @override
  void didUpdateWidget(covariant _PillCell old) {
    super.didUpdateWidget(old);
    if (old.day.done != widget.day.done) {
      _flipped = false;
    } else if (!widget.day.done &&
        widget.day.takenCount > old.day.takenCount) {
      // 여러 번 중 일부만 먹었을 때: 잠깐 열렸다가 다시 닫힘
      _flipped = true;
      final turn = ++_turn;
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (mounted && turn == _turn) setState(() => _flipped = false);
      });
    }
  }

  // 오늘 칸이고 아직 다 안 먹었으면 기록, 나머지는 뚜껑만 열고 닫기
  void _tap() {
    final take = widget.onTake;
    if (take != null && !widget.day.done) {
      take();
    } else {
      _toggle();
    }
  }

  void _toggle() {
    _turn++;
    setState(() => _flipped = !_flipped);
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final c = widget.colors;
    final still = MediaQuery.of(context).disableAnimations;
    final lidTime = still ? Duration.zero : const Duration(milliseconds: 550);
    final pillTime = still ? Duration.zero : const Duration(milliseconds: 900);

    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: _tap,
      onLongPress: widget.onHold,
      label:
          '${day.name}요일 ${day.badge ?? ''} ${day.done ? '다 먹었어요' : ''}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        onLongPress: widget.onHold,
        child: SizedBox(
          height: _height,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              // 움푹 파인 칸
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.22, 0.6, 1],
                    colors: [
                      c.deep(0.5),
                      c.deep(0.25),
                      c.light(0.08),
                      c.light(0.4),
                    ],
                  ),
                ),
              ),
              // 다 먹은 날 체크
              Center(
                child: AnimatedScale(
                  scale: day.done ? 1 : 0,
                  duration: pillTime,
                  curve: const Interval(0.65, 1, curve: Curves.easeOutBack),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFFAF2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 24,
                      color: c.deep(0.35),
                    ),
                  ),
                ),
              ),
              // 알약
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < day.pills.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          left: i == 0 ? 0 : 3,
                          top: i.isOdd ? 16 : 0,
                          bottom: i.isOdd ? 0 : 12,
                        ),
                        child: AnimatedSlide(
                          offset: Offset(0, day.pills[i] ? -2 : 0),
                          duration: pillTime,
                          curve: const Interval(
                            0.5,
                            1,
                            curve: Curves.easeInBack,
                          ),
                          child: AnimatedOpacity(
                            opacity: day.pills[i] ? 0 : 1,
                            duration: pillTime,
                            curve: const Interval(0.75, 1),
                            child: i.isEven ? _capsule(c) : _tablet(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // 뚜껑
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: _open ? 1 : 0),
                duration: lidTime,
                curve: Curves.easeOutBack,
                builder: (_, t, child) => Transform(
                  alignment: Alignment.topCenter,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0016)
                    ..rotateX(-98 * math.pi / 180 * t),
                  child: child,
                ),
                child: _lid(c, day),
              ),
              if (day.badge != null || day.done)
                Positioned(
                  left: 7,
                  top: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFAF2),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      day.badge ?? day.name,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.text,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lid(_BoxColors c, PillDay day) {
    final colors = day.isToday
        ? [
            c.deep(0.12).withValues(alpha: 0.88),
            c.deep(0.38).withValues(alpha: 0.86),
            c.deep(0.5).withValues(alpha: 0.88),
          ]
        : [
            Colors.white.withValues(alpha: 0.55),
            c.light(0.55).withValues(alpha: 0.48),
            c.light(0.3).withValues(alpha: 0.58),
          ];

    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0, 0.4, 1],
              colors: colors,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: day.isToday ? 0.4 : 0.7),
              width: 1.5,
            ),
          ),
        ),
        // 안쪽 테두리 (볼록해 보이게)
        Padding(
          padding: const EdgeInsets.all(5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
          ),
        ),
        // 반짝이는 빛
        Align(
          alignment: const Alignment(0.6, -0.78),
          child: FractionallySizedBox(
            widthFactor: 0.38,
            child: Container(
              height: 7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.85),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        // 볼록한 요일 글자
        Center(
          child: Text(
            day.name,
            style: TextStyle(
              fontSize: 28,
              height: 1.1,
              fontWeight: FontWeight.w800,
              color: c.light(0.72).withValues(alpha: 0.75),
              shadows: [
                Shadow(
                  color: Colors.white.withValues(alpha: 0.8),
                  offset: const Offset(0, -1.2),
                  blurRadius: 1,
                ),
                Shadow(
                  color: c.deep(0.6).withValues(alpha: 0.6),
                  offset: const Offset(0, 1.8),
                  blurRadius: 2,
                ),
              ],
            ),
          ),
        ),
        // 손잡이
        Positioned(
          left: 0,
          right: 0,
          bottom: -4,
          child: Center(
            child: Container(
              width: 36,
              height: 7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.light(0.8), c.light(0.2)],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static final List<BoxShadow> _pillShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.22),
      blurRadius: 5,
      offset: const Offset(0, 4),
    ),
  ];

  Widget _capsule(_BoxColors c) => Transform.rotate(
    angle: -0.42,
    child: Container(
      width: 36,
      height: 17,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        boxShadow: _pillShadow,
        gradient: LinearGradient(
          stops: const [0.5, 0.5],
          colors: [c.deep(0.2), const Color(0xFFFFFAF2)],
        ),
      ),
    ),
  );

  Widget _tablet() => Container(
    width: 21,
    height: 21,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: _pillShadow,
      gradient: const RadialGradient(
        center: Alignment(-0.3, -0.45),
        radius: 0.9,
        colors: [Colors.white, Color(0xFFF0E2CE)],
      ),
    ),
    child: Center(
      child: Container(width: 1.5, height: 15, color: const Color(0xFFD9CBB8)),
    ),
  );
}