import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/user_profile.dart';

class StadiumHeaderCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const StadiumHeaderCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final isHc = Theme.of(context).colorScheme.primary == AppColors.hcPrimary;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        gradient: isHc
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.stadiumEmerald,
                  AppColors.pitchGreen,
                  Color(0xFF0A3D28),
                ],
              ),
        color: isHc ? AppColors.hcSurface : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isHc
              ? AppColors.hcPrimary
              : AppColors.trophyGold.withValues(alpha: 0.45),
          width: isHc ? 2 : 1.2,
        ),
        boxShadow: isHc
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: child,
    );
  }
}

class AvatarBadge extends StatelessWidget {
  final String avatarId;
  final double size;

  const AvatarBadge({super.key, required this.avatarId, this.size = 56});

  @override
  Widget build(BuildContext context) {
    final preset = AvatarPreset.byId(avatarId);
    return Semantics(
      label: 'Player avatar: ${preset.label}',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Color(preset.colorHex),
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.trophyGold, width: 2.5),
        ),
        alignment: Alignment.center,
        child: Text(
          preset.emoji,
          style: TextStyle(fontSize: size * 0.46),
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? accentColor;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      label: '$label: $value',
      readOnly: true,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent, size: 22),
              const SizedBox(height: 6),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color color;

  const InfoBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
    this.color = AppColors.boundaryBlue,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.7), width: 1.4),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
