import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

class AccessibilitySetupScreen extends StatefulWidget {
  final AppState appState;
  const AccessibilitySetupScreen({super.key, required this.appState});

  @override
  State<AccessibilitySetupScreen> createState() => _AccessibilitySetupScreenState();
}

class _AccessibilitySetupScreenState extends State<AccessibilitySetupScreen> {
  bool _confirmedVi = false;

  Future<void> _chooseYes() async {
    setState(() => _confirmedVi = true);
    await widget.appState.accessibility.announce(
      context,
      'Visually Impaired Mode Enabled. TalkBack labels, large touch targets, and spoken game announcements are now active.',
      forceSpeak: true,
    );
  }

  Future<void> _proceed(bool vi) async {
    await widget.appState.completeAccessibilitySetup(visuallyImpaired: vi);
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.appState.isBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('Accessibility Setup')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _confirmedVi
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StadiumHeaderCard(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          const Icon(Icons.accessibility_new, size: 64, color: AppColors.trophyGold),
                          const SizedBox(height: 16),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              'Visually Impaired Mode Enabled.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Full TalkBack compatibility, large touch targets, high-contrast theme, '
                            'spoken scores, wickets, player names, and tournament updates are active.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70, height: 1.4, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      onPressed: busy ? null : () => _proceed(true),
                      child: busy
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : const Text('Enter Lucky Hand Cricket'),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StadiumHeaderCard(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          const Icon(Icons.hearing, size: 60, color: AppColors.trophyGold),
                          const SizedBox(height: 18),
                          Semantics(
                            header: true,
                            child: Text(
                              'Are you visually impaired?',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Lucky Hand Cricket supports full TalkBack screen-reader gameplay, '
                            'spoken match updates, high-contrast colours, and large accessible controls.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70, height: 1.4, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Semantics(
                      button: true,
                      label: 'Yes, I am visually impaired. Enable Visually Impaired Mode.',
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 72),
                          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        onPressed: busy ? null : _chooseYes,
                        icon: const Icon(Icons.check_circle, size: 28),
                        label: const Text('Yes'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      button: true,
                      label: 'No, continue with the standard interface.',
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 72),
                          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                        onPressed: busy ? null : () => _proceed(false),
                        icon: const Icon(Icons.arrow_forward, size: 26),
                        label: const Text('No'),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
