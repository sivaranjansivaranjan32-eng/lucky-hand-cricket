import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

class GoogleConfirmScreen extends StatelessWidget {
  final AppState appState;
  const GoogleConfirmScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final pending = appState.pendingGoogle;
    final email = pending?.email ?? '';
    final name = pending?.displayName ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Google Account')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StadiumHeaderCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.verified_user, size: 54, color: AppColors.trophyGold),
                    const SizedBox(height: 14),
                    Text(
                      'Welcome!',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: 10),
                    if (name.isNotEmpty) ...[
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Semantics(
                      label: 'Google Account: $email',
                      child: Text(
                        'Google Account: $email',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.trophyGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Continue with this account?',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              if (appState.errorMessage != null) ...[
                const SizedBox(height: 16),
                InfoBanner(
                  message: appState.errorMessage!,
                  icon: Icons.error_outline,
                  color: AppColors.wicketRed,
                ),
              ],
              const SizedBox(height: 26),
              ElevatedButton.icon(
                onPressed: appState.isBusy ? null : appState.confirmGoogleSignIn,
                icon: const Icon(Icons.check_circle_outline),
                label: appState.isBusy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Yes, Continue'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: appState.isBusy ? null : appState.cancelGoogleConfirm,
                icon: const Icon(Icons.switch_account),
                label: const Text('Choose Another Account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
