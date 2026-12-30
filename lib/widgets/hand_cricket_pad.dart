import 'package:flutter/material.dart';
import '../config/app_theme.dart';

class HandCricketPad extends StatelessWidget {
  final bool isBatting;
  final bool enabled;
  final int? selectedNumber;
  final ValueChanged<int> onPick;

  const HandCricketPad({
    super.key,
    required this.isBatting,
    required this.enabled,
    required this.onPick,
    this.selectedNumber,
  });

  static const Map<int, String> _handGlyph = {
    1: '☝️',
    2: '✌️',
    3: '🤟',
    4: '🖖',
    5: '🖐️',
    6: '👍',
  };

  @override
  Widget build(BuildContext context) {
    final roleLabel = isBatting ? 'batting' : 'bowling';
    final isHc = Theme.of(context).colorScheme.primary == AppColors.hcPrimary;

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: List.generate(6, (idx) {
        final num = idx + 1;
        final isSelected = selectedNumber == num;
        final bg = !enabled
            ? Colors.white12
            : isSelected
                ? AppColors.trophyGold
                : (isHc ? AppColors.hcSurface : AppColors.cardSurface);
        final fg = isSelected ? const Color(0xFF1A1400) : Colors.white;
        final borderColor = isSelected
            ? Colors.white
            : (isHc ? AppColors.hcPrimary : AppColors.brightTurf.withValues(alpha: 0.6));

        return Semantics(
          button: true,
          enabled: enabled,
          selected: isSelected,
          label: 'Number $num, Select $roleLabel number.',
          hint: isBatting
              ? 'Double tap to play $num runs'
              : 'Double tap to bowl $num',
          child: Material(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: enabled ? () => onPick(num) : null,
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
                      _handGlyph[num] ?? '',
                      style: const TextStyle(fontSize: 22),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$num',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: fg,
                      ),
                    ),
                    Text(
                      isBatting ? 'RUN${num == 1 ? '' : 'S'}' : 'BOWL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: fg.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
