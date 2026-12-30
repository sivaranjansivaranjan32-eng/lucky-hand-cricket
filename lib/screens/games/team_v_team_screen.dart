import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../models/team_models.dart';
import '../../models/tournament_models.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_chat_sheet.dart';
import '../tournament/tournament_dashboard_screen.dart';
import 'online_match_screen.dart';

class TeamVTeamScreen extends StatefulWidget {
  final AppState appState;
  const TeamVTeamScreen({super.key, required this.appState});

  @override
  State<TeamVTeamScreen> createState() => _TeamVTeamScreenState();
}

class _TeamVTeamScreenState extends State<TeamVTeamScreen> {
  final _joinCodeCtrl = TextEditingController();

  @override
  void dispose() {
    _joinCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCreateTeamDialog() async {
    final nameCtrl = TextEditingController();
    String selectedLogo = TeamLogoPreset.all.first.id;
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Create Cricket Team'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  maxLength: 50,
                  decoration: const InputDecoration(labelText: 'Team Name'),
                ),
                const SizedBox(height: 10),
                const Text('Select Team Logo:', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: TeamLogoPreset.all.map((logo) {
                    final sel = selectedLogo == logo.id;
                    return ChoiceChip(
                      selected: sel,
                      label: Text('${logo.emoji} ${logo.label}'),
                      onSelected: (_) => setModalState(() => selectedLogo = logo.id),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create Team'),
            ),
          ],
        ),
      ),
    );
    if (created == true && nameCtrl.text.trim().length >= 2) {
      await widget.appState.createTeam(
        name: nameCtrl.text.trim(),
        logoId: selectedLogo,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Team created! Share the invite code to recruit players.')),
        );
      }
    }
  }

  Future<void> _showCreateTeamTournamentDialog() async {
    final nameCtrl = TextEditingController();
    final rulesCtrl = TextEditingController(text: '2 overs per match, 3 wickets, knockout semi-finals and final.');
    String format = 'T20 Knockout';
    int teamCount = 4;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Create Team Tournament'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Tournament Name'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: format,
                  decoration: const InputDecoration(labelText: 'Format'),
                  items: const [
                    DropdownMenuItem(value: 'T20 Knockout', child: Text('T20 Knockout')),
                    DropdownMenuItem(value: 'League + Finals', child: Text('League + Finals')),
                    DropdownMenuItem(value: 'Express Cup', child: Text('Express Cup')),
                  ],
                  onChanged: (v) => setModalState(() => format = v!),
                ),
                const SizedBox(height: 10),
                Text('Participating Teams: $teamCount'),
                Slider(
                  value: teamCount.toDouble(),
                  min: 4,
                  max: 8,
                  divisions: 2,
                  onChanged: (v) => setModalState(() => teamCount = v.round()),
                ),
                TextField(
                  controller: rulesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Tournament Rules'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (created == true && nameCtrl.text.trim().length >= 2) {
      final s = widget.appState.session!;
      final myTeamName = widget.appState.myTeams.isNotEmpty
          ? widget.appState.myTeams.first.name
          : '${widget.appState.profile?.displayName ?? "My"} XI';
      final teamNames = [
        myTeamName,
        'Emerald Strikers',
        'Thunder Bolts',
        'Golden Tigers',
        if (teamCount >= 6) ...['Ocean Titans', 'Fire Kings'],
        if (teamCount >= 8) ...['Royal Crown XI', 'Phoenix Club'],
      ];
      final entries = teamNames
          .asMap()
          .entries
          .map((e) => TournamentTeamEntry(
                id: 't_${e.key}',
                name: e.value,
                countryCode: 'CL',
                flagEmoji: '🛡️',
                captainName: e.key == 0
                    ? (widget.appState.profile?.displayName ?? 'Captain')
                    : 'AI Captain',
                isUserTeam: e.key == 0,
              ))
          .toList();
      final fixtures = <TournamentFixture>[];
      int fx = 1;
      for (int i = 0; i < entries.length; i += 2) {
        fixtures.add(TournamentFixture(
          id: 'fx_$fx',
          stage: 'Group',
          teamA: entries[i].name,
          teamB: entries[(i + 1) % entries.length].name,
        ));
        fx++;
      }
      final standings = entries.map((e) => TournamentStanding(teamName: e.name)).toList();
      final t = BccTournament(
        tournamentId: 'teamt_${DateTime.now().millisecondsSinceEpoch}',
        ownerUid: s.uid,
        type: 'team',
        name: nameCtrl.text.trim(),
        format: format,
        rulesSummary: rulesCtrl.text.trim(),
        status: 'group',
        teams: entries,
        fixtures: fixtures,
        standings: standings,
        participantUids: [s.uid],
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      );
      await widget.appState.saveTournament(t);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TournamentDashboardScreen(
            appState: widget.appState,
            tournament: t,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final teams = widget.appState.myTeams;
    return Scaffold(
      appBar: AppBar(title: const Text('Team vs Team')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const StadiumHeaderCard(
            child: Column(
              children: [
                Icon(Icons.groups, size: 46, color: AppColors.trophyGold),
                SizedBox(height: 8),
                Text(
                  'Team Cricket Battles',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 4),
                Text(
                  'Create clubs, invite teammates, assign captains, chat, play Quick Team Matches, or run Team Tournaments.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final match = await widget.appState.createOnlineMatch(
                      mode: GameMode.teamVTeam,
                      totalOvers: 3,
                      totalWickets: 5,
                      teamAId: teams.isNotEmpty ? teams.first.teamId : '',
                    );
                    if (!context.mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OnlineMatchScreen(
                          appState: widget.appState,
                          matchId: match.matchId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.flash_on),
                  label: const Text('Quick Team Match'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _showCreateTeamTournamentDialog,
            icon: const Icon(Icons.emoji_events),
            label: const Text('Create Team Tournament'),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'MY TEAMS',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.trophyGold,
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              TextButton.icon(
                onPressed: _showCreateTeamDialog,
                icon: const Icon(Icons.add),
                label: const Text('Create Team'),
              ),
            ],
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _joinCodeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Join Team by Code',
                        hintText: 'Invite code',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(80, 50)),
                    onPressed: () async {
                      final err = await widget.appState.joinTeamByCode(_joinCodeCtrl.text);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(err ?? 'Joined team successfully!')),
                        );
                      }
                    },
                    child: const Text('Join'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (teams.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'You have not joined a team yet. Create your own team or enter a friend\'s team invite code above!',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          else
            ...teams.map((t) {
              final logo = TeamLogoPreset.byId(t.logoId);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Color(logo.colorHex),
                            child: Text(logo.emoji, style: const TextStyle(fontSize: 22)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                Text('Captain: ${t.captainName}  •  Members: ${t.memberIds.length}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.copy, size: 16),
                            label: Text('Code: ${t.inviteCode}'),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: t.inviteCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Team invite code copied!')),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          ActionChip(
                            avatar: const Icon(Icons.chat, size: 16),
                            label: const Text('Team Chat'),
                            onPressed: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: AppColors.darkSurface,
                                builder: (_) => MatchChatSheet(
                                  appState: widget.appState,
                                  parentPath: 'teams/${t.teamId}',
                                  title: '${t.name} Chat',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
