import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/hand_cricket_engine.dart';

/// Hand cricket number pad matching the reference 0, 1, 2, 3, 4, 6 selection (no 5).
/// Bowler 6 vs Batsman 0 awards 5 runs. Matching numbers = OUT.
class HandCricketPad extends StatelessWidget {
  final bool isBatting;
  final bool enabled;
  final int? selectedNumber;
  final ValueChanged<int> onPick;
  final bool showRuleHint;

  const HandCricketPad({
    super.key,
    required this.isBatting,
    required this.enabled,
    required this.onPick,
    this.selectedNumber,
    this.showRuleHint = true,
  });

  static const Map<int, String> _handGlyph = {
    0: '✊',
    1: '☝️',
    2: '✌️',
    3: '🤟',
    4: '🖖',
    6: '👍',
  };

  @override
  Widget build(BuildContext context) {
    final roleLabel = isBatting ? 'batting' : 'bowling';
    final isHc = Theme.of(context).colorScheme.primary == AppColors.hcPrimary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.12,
          children: HandCricketRules.selectableNumbers.map((n) {
            final isSelected = selectedNumber == n;
            final bg = !enabled
                ? Colors.white12
                : isSelected
                    ? AppColors.trophyGold
                    : (isHc ? AppColors.hcSurface : AppColors.cardSurface);
            final fg = isSelected ? const Color(0xFF1A1400) : Colors.white;
            final borderColor = isSelected
                ? Colors.white
                : (n == 0 || n == 6
                    ? AppColors.trophyGold.withValues(alpha: 0.75)
                    : (isHc ? AppColors.hcPrimary : AppColors.brightTurf.withValues(alpha: 0.6)));

            final subText = isBatting
                ? (n == 0 ? 'DEFENSE' : 'RUN${n == 1 ? '' : 'S'}')
                : (n == 0 ? 'DOT BOWL' : 'BOWL $n');

            final semanticLabel = isBatting
                ? (n == 0
                    ? 'Number 0, Defense. Scores 5 runs if bowler plays 6, otherwise 0 runs.'
                    : 'Number $n, Select batting number.')
                : (n == 6
                    ? 'Number 6, Select bowling number. Concedes 5 runs if batsman plays 0.'
                    : 'Number $n, Select $roleLabel number.');

            return Semantics(
              button: true,
              enabled: enabled,
              selected: isSelected,
              label: semanticLabel,
              hint: isBatting
                  ? (n == 0 ? 'Double tap to defend with 0' : 'Double tap to play $n runs')
                  : 'Double tap to bowl $n',
              child: Material(
                color: bg,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: enabled ? () => onPick(n) : null,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: enabled ? borderColor : Colors.white24,
                        width: isSelected ? 3 : 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _handGlyph[n] ?? '',
                          style: const TextStyle(fontSize: 22),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$n',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: fg,
                          ),
                        ),
                        Text(
                          subText,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: fg.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (showRuleHint) ...[
          const SizedBox(height: 8),
          Semantics(
            label: 'Numbers 0, 1, 2, 3, 4, and 6 only. Same number is out. Bowler 6 vs Batsman 0 gives 5 runs.',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Text(
                'Same pick = OUT  •  Bowler 6 vs Batter 0 = 5 runs  •  No 5 ball',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: Colors.white70, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
