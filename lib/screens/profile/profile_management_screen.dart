import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/user_profile.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

class ProfileManagementScreen extends StatefulWidget {
  final AppState appState;
  const ProfileManagementScreen({super.key, required this.appState});

  @override
  State<ProfileManagementScreen> createState() => _ProfileManagementScreenState();
}

class _ProfileManagementScreenState extends State<ProfileManagementScreen> {
  final _nameCtrl = TextEditingController();
  late String _selectedAvatarId;
  bool _saving = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    final p = widget.appState.profile;
    _nameCtrl.text = p?.displayName ?? '';
    _selectedAvatarId = p?.avatarId ?? AvatarPreset.all.first.id;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _nameCtrl.dispose();
    super.dispose();
  }

  String _formatCooldown(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}h ${m.toString().padLeft(2, '0')}m ${s.toString().padLeft(2, '0')}s';
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final err = await widget.appState.updateProfile(
      newDisplayName: _nameCtrl.text.trim(),
      newAvatarId: _selectedAvatarId,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.wicketRed,
          content: Text(err),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.appState.profile;
    final email = widget.appState.privateSettings?.email ?? widget.appState.session?.email ?? '';
    final remaining = p?.usernameChangeCooldownRemaining ?? Duration.zero;
    final canChange = remaining == Duration.zero;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile Management')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: AvatarBadge(avatarId: _selectedAvatarId, size: 90)),
          const SizedBox(height: 18),
          if (!canChange) ...[
            InfoBanner(
              message:
                  'You can change your username again after the 24-hour waiting period.\n'
                  'Time remaining: ${_formatCooldown(remaining)}',
              icon: Icons.lock_clock,
              color: AppColors.trophyGold,
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            controller: _nameCtrl,
            maxLength: 40,
            enabled: canChange,
            decoration: InputDecoration(
              labelText: 'Display Name (Username)',
              prefixIcon: const Icon(Icons.person_outline),
              helperText: canChange
                  ? 'You can update your username once every 24 hours.'
                  : 'Locked until 24-hour cooldown finishes.',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            readOnly: true,
            controller: TextEditingController(text: email),
            decoration: const InputDecoration(
              labelText: 'Registered Email (Read-Only)',
              prefixIcon: Icon(Icons.email_outlined),
              helperText: 'Google/account email cannot be modified here.',
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Select Profile Picture / Avatar',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: AvatarPreset.all.length,
            itemBuilder: (_, i) {
              final preset = AvatarPreset.all[i];
              final sel = preset.id == _selectedAvatarId;
              return Semantics(
                button: true,
                selected: sel,
                label: '${preset.label} avatar',
                child: InkWell(
                  borderRadius: BorderRadius.circular(40),
                  onTap: () => setState(() => _selectedAvatarId = preset.id),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(preset.colorHex),
                      border: Border.all(
                        color: sel ? AppColors.trophyGold : Colors.white24,
                        width: sel ? 4 : 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(preset.emoji, style: const TextStyle(fontSize: 28)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 26),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save Changes'),
          ),
        ],
      ),
    );
  }
}
