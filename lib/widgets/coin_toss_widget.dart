import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/hand_cricket_engine.dart';
import '../widgets/common_widgets.dart';

/// Animated fair Heads & Tails coin flip widget used in Computer, Series,
/// Tournament, and Online Multiplayer matches.
/// Full TalkBack accessibility labels and sound/vibration callbacks included.
class CoinTossWidget extends StatefulWidget {
  final String subtitle;
  final Future<void> Function()? onFlipStart;
  final void Function(CoinSide calledSide) onCall;
  final bool busy;
  final CoinSide? resultSide;
  final CoinSide? calledSide;
  final bool? didWin;

  const CoinTossWidget({
    super.key,
    this.subtitle = 'Choose HEADS or TAILS for a fair coin toss!',
    this.onFlipStart,
    required this.onCall,
    this.busy = false,
    this.resultSide,
    this.calledSide,
    this.didWin,
  });

  @override
  State<CoinTossWidget> createState() => _CoinTossWidgetState();
}

class _CoinTossWidgetState extends State<CoinTossWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  CoinSide? _pendingCall;
  bool _flipping = false;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  Future<void> _triggerFlip(CoinSide side) async {
    if (_flipping || widget.busy) return;
    setState(() {
      _pendingCall = side;
      _flipping = true;
    });
    await widget.onFlipStart?.call();
    _spinCtrl.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 980));
    if (!mounted) return;
    setState(() => _flipping = false);
    widget.onCall(side);
  }

  @override
  Widget build(BuildContext context) {
    final displaySide = widget.resultSide ?? _pendingCall ?? CoinSide.heads;
    final hasResult = widget.resultSide != null && widget.didWin != null;

    return StadiumHeaderCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _spinCtrl,
            builder: (_, _) {
              final angle = _flipping ? _spinCtrl.value * math.pi * 6 : 0.0;
              final showBack = math.cos(angle) < 0;
              final label = _flipping
                  ? (showBack ? 'T' : 'H')
                  : (displaySide == CoinSide.heads ? 'H' : 'T');
              final sub = _flipping
                  ? (showBack ? 'TAILS' : 'HEADS')
                  : displaySide.label;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0018)
                  ..rotateY(angle),
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: showBack
                          ? const [Color(0xFFFFE57F), Color(0xFFCC9900)]
                          : const [Color(0xFFFFF1A8), AppColors.trophyGold, Color(0xFFB8860B)],
                    ),
                    border: Border.all(color: Colors.white70, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.trophyGold.withValues(alpha: 0.45),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A2408),
                        ),
                      ),
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          color: Color(0xFF1A2408),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            _flipping
                ? 'Flipping the coin...'
                : (hasResult
                    ? (widget.didWin! ? 'You won the toss!' : 'You lost the toss!')
                    : 'Coin Toss — Heads or Tails'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: hasResult
                  ? (widget.didWin! ? AppColors.brightTurf : AppColors.warmAmber)
                  : Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasResult
                ? 'You called ${widget.calledSide?.label ?? "—"} • Coin landed on ${widget.resultSide!.label}.'
                : widget.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13.5),
          ),
          if (!hasResult) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Call Heads for the coin toss',
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        backgroundColor: AppColors.trophyGold,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: (_flipping || widget.busy)
                          ? null
                          : () => _triggerFlip(CoinSide.heads),
                      icon: const Icon(Icons.monetization_on),
                      label: const Text(
                        'HEADS',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Call Tails for the coin toss',
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        backgroundColor: AppColors.boundaryBlue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: (_flipping || widget.busy)
                          ? null
                          : () => _triggerFlip(CoinSide.tails),
                      icon: const Icon(Icons.stars),
                      label: const Text(
                        'TAILS',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
