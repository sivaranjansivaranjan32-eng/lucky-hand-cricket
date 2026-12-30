import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/user_profile.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

class ProfileSetupScreen extends StatefulWidget {
  final AppState appState;
  const ProfileSetupScreen({super.key, required this.appState});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameCtrl = TextEditingController();
  String _selectedAvatarId = AvatarPreset.all.first.id;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.appState.session?.displayName ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a player name (at least 2 characters).')),
      );
      return;
    }
    await widget.appState.completeProfileSetup(
      displayName: name,
      avatarId: _selectedAvatarId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    return Scaffold(
      appBar: AppBar(title: const Text('Set Up Your Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: AvatarBadge(avatarId: _selectedAvatarId, size: 88)),
              const SizedBox(height: 18),
              if (state.errorMessage != null) ...[
                InfoBanner(
                  message: state.errorMessage!,
                  icon: Icons.error_outline,
                  color: AppColors.wicketRed,
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _nameCtrl,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Display Name',
                  hintText: 'e.g. Arun Kumar',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Registered Email: ${state.session?.email ?? ''}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Text(
                'Choose Your Cricket Avatar',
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
                  final selected = preset.id == _selectedAvatarId;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: '${preset.label} avatar',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(40),
                      onTap: () => setState(() => _selectedAvatarId = preset.id),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(preset.colorHex),
                          border: Border.all(
                            color: selected ? AppColors.trophyGold : Colors.white24,
                            width: selected ? 4 : 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(preset.emoji, style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              const InfoBanner(
                message: 'Note: After setup, your username can be changed once every 24 hours.',
                icon: Icons.schedule,
                color: AppColors.trophyGold,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: state.isBusy ? null : _save,
                child: state.isBusy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save & Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
