import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../config/firebase_config.dart';
import '../../widgets/common_widgets.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: const [
          InfoBanner(
            message: 'How to Play Hand Cricket',
            icon: Icons.sports_cricket,
            color: AppColors.trophyGold,
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '1. Win the Toss (Odd or Even) and choose to Bat or Bowl.\n'
                '2. Both players pick a number between 1 and 6 simultaneously.\n'
                '3. If BOTH pick the same number, the batsman is OUT!\n'
                '4. If numbers differ, the batsman scores their chosen number.\n'
                '5. After overs or wickets complete, chase the target in the 2nd innings.',
                style: TextStyle(height: 1.5),
              ),
            ),
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Accessibility Tips:\n'
                '• Enable Visually Impaired Mode inside More → Accessibility Settings.\n'
                '• Every 1–6 button announces its role ("Number 4, Select batting number.").\n'
                '• Scores, wickets, boundaries, and commentary announce automatically.',
                style: TextStyle(height: 1.5),
              ),
            ),
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Multiplayer & BCC Tournament Tips:\n'
                '• Use Invite Codes in One vs One and Team vs Team to play with friends.\n'
                '• In BCC Tournament, choose players strictly in order: Wicket Keepers (2), Batsmen (8), All-Rounders (1), Bowlers (3).\n'
                '• Note: Bundled player entries are clearly tagged (Sample) and editable.',
                style: TextStyle(height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About Lucky Hand Cricket')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          StadiumHeaderCard(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  FirebaseConfig.appName,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Version ${FirebaseConfig.appVersion} (Build ${FirebaseConfig.buildNumber})',
                  style: TextStyle(color: AppColors.trophyGold),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Lucky Hand Cricket is an original, accessible Android cricket game combining '
                'fast hand cricket battles, real-time multiplayer, team clubs, BCC Tournament '
                'squad building, and multilingual AI commentary in Tamil, English, Hindi, Telugu, '
                'Kannada, and Malayalam.\n\n'
                'Backend: Firebase Authentication & Cloud Firestore Enterprise (Starter Tier free plan).',
                style: TextStyle(height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: const [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Your Privacy & Security\n\n'
                '• Authentication: Sign-in is handled securely through Firebase Authentication (Google Sign-In or Email & Password). Lucky Hand Cricket never asks for or stores your Google password.\n'
                '• Profile Separation: Your email address and personal settings are stored privately in owner-only database records. Other players can only see your display name, avatar, and match statistics.\n'
                '• Username Protection: Display name edits are restricted to once every 24 hours and enforced by backend security rules.\n'
                '• Safety Controls: In-game chat includes instant reporting and blocking controls.\n'
                '• Data Ownership: You can log out at any time from More → Logout.',
                style: TextStyle(height: 1.55),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
