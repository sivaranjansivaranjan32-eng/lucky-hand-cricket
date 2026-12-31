import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../games/computer_match_screen.dart';
import '../games/one_v_one_lobby_screen.dart';
import '../games/team_v_team_screen.dart';
import '../more/more_tab.dart';
import '../more/notifications_screen.dart';
import '../profile/profile_tab.dart';
import '../tournament/bcc_tournament_screen.dart';

class MainDashboard extends StatefulWidget {
  final AppState appState;
  const MainDashboard({super.key, required this.appState});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  // Primary navigation strictly contains Profile and More, with Play Modes
  // directly accessible from the clean dashboard home view.
  int _selectedTab = 0; // 0 = Play (Dashboard), 1 = Profile, 2 = More

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final unread = state.unreadNotificationCount;

    final body = switch (_selectedTab) {
      1 => ProfileTab(appState: state),
      2 => MoreTab(appState: state),
      _ => _buildPlayDashboard(context, state),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedTab == 1
              ? 'Profile'
              : (_selectedTab == 2 ? 'More' : 'Lucky Hand Cricket'),
        ),
        actions: [
          Semantics(
            button: true,
            label: unread > 0
                ? 'Notifications, $unread unread'
                : 'Notifications',
            child: Stack(
              children: [
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotificationsScreen(appState: state),
                      ),
                    );
                  },
                ),
                if (unread > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.wicketRed,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        unread > 9 ? '9+' : '$unread',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshDashboardData,
        child: body,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (i) => setState(() => _selectedTab = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_cricket),
            label: 'Play',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.more_horiz),
            label: 'More',
          ),
        ],
      ),
    );
  }

  Widget _buildPlayDashboard(BuildContext context, AppState state) {
    final p = state.profile;
    final name = p?.displayName ?? 'Player';
    final emailVerified = state.session?.emailVerified ?? true;
    final isEmailAuth = state.session?.provider == 'email';

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        if (state.cloudSyncNotice != null) ...[
          InfoBanner(
            message: state.cloudSyncNotice!,
            icon: Icons.cloud_queue,
            color: AppColors.trophyGold,
          ),
          const SizedBox(height: 12),
        ],
        if (isEmailAuth && !emailVerified) ...[
          Card(
            color: AppColors.warmAmber.withValues(alpha: 0.16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.mark_email_unread, color: AppColors.trophyGold),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Verify Your Email Address',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Check ${state.session?.email ?? 'your inbox'} to verify your account.',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () async {
                          final msg = await state.resendVerificationEmail();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(msg)));
                          }
                        },
                        child: const Text('Resend Email'),
                      ),
                      TextButton(
                        onPressed: () async {
                          final ok = await state.refreshEmailVerified();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? 'Email verified!'
                                    : 'Still pending verification.'),
                              ),
                            );
                          }
                        },
                        child: const Text('I Verified'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        StadiumHeaderCard(
          child: Row(
            children: [
              AvatarBadge(avatarId: p?.avatarId ?? 'bat_gold', size: 62),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13),
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Matches: ${p?.matchesPlayed ?? 0}  •  Wins: ${p?.matchesWon ?? 0}  •  Runs: ${p?.runsScored ?? 0}',
                      style: const TextStyle(
                        color: AppColors.trophyGold,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Semantics(
          header: true,
          child: Text(
            'GAME MODES',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.trophyGold,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
          ),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          title: 'Play with Computer',
          subtitle: 'Practice mode • Easy, Medium & Hard AI • Toss, overs & wickets',
          icon: Icons.smart_toy,
          badge: 'OFFLINE / AI',
          accentColor: AppColors.brightTurf,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ComputerMatchScreen(appState: state)),
          ),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          title: 'One vs One',
          subtitle: 'Real-time online multiplayer • Invite code • Live chat & commentary',
          icon: Icons.people,
          badge: 'ONLINE',
          accentColor: AppColors.boundaryBlue,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => OneVOneLobbyScreen(appState: state)),
          ),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          title: 'Team vs Team',
          subtitle: 'Create or join clubs • Assign captain • Quick match & team tournament',
          icon: Icons.groups,
          badge: 'CLUBS',
          accentColor: AppColors.warmAmber,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => TeamVTeamScreen(appState: state)),
          ),
        ),
        const SizedBox(height: 12),
        _ModeCard(
          title: 'BCC Tournament',
          subtitle: '90 Overs, 2000s, 2010s, 2020s • Squad builder • Points table & finals',
          icon: Icons.emoji_events,
          badge: 'FEATURED',
          accentColor: AppColors.trophyGold,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => BccTournamentScreen(appState: state)),
          ),
        ),
        const SizedBox(height: 18),
        if (state.isVisuallyImpaired)
          const InfoBanner(
            message: 'Visually Impaired Mode is active. Double tap any card to open it.',
            icon: Icons.accessibility_new,
            color: AppColors.trophyGold,
          ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String badge;
  final Color accentColor;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badge,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accentColor.withValues(alpha: 0.7)),
                  ),
                  child: Icon(icon, color: accentColor, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right, color: Colors.white54),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
