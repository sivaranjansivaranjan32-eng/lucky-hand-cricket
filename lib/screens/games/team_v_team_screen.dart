import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../models/team_models.dart';
import '../../models/tournament_models.dart';
import '../../services/app_state.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_chat_sheet.dart';
import '../tournament/tournament_dashboard_screen.dart';
import 'team_match_room_screen.dart';

class TeamVTeamScreen extends StatefulWidget {
  final AppState appState;
  const TeamVTeamScreen({super.key, required this.appState});

  @override
  State<TeamVTeamScreen> createState() => _TeamVTeamScreenState();
}

class _TeamVTeamScreenState extends State<TeamVTeamScreen> {
  final _joinCodeCtrl = TextEditingController();
  Timer? _pollTimer;
  List<OnlineMatch> _openTeamRooms = [];
  bool _loadingRooms = true;
  String? _roomError;

  @override
  void initState() {
    super.initState();
    _refreshTeamRooms(silent: false);
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 3000),
      (_) => _refreshTeamRooms(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _joinCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshTeamRooms({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loadingRooms = true);
    try {
      final list = await widget.appState.findWaitingMatches(modeFilter: 'team_v_team');
      if (!mounted) return;
      setState(() {
        _openTeamRooms = list;
        _roomError = null;
        _loadingRooms = false;
      });
    } on FirestoreException catch (fe) {
      if (!mounted) return;
      setState(() {
        _roomError = fe.friendlyMessage;
        _loadingRooms = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _roomError = e.toString();
        _loadingRooms = false;
      });
    }
  }

  Future<void> _showCreateTeamMatchDialog() async {
    int playersPerTeam = 5;
    int overs = 5;
    int wickets = 5;
    final myTeamName = widget.appState.myTeams.isNotEmpty
        ? widget.appState.myTeams.first.name
        : '${widget.appState.profile?.displayName ?? "My"} XI';
    final teamACtrl = TextEditingController(text: myTeamName);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Create Team Match Room'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: teamACtrl,
                  decoration: const InputDecoration(labelText: 'Your Team Name'),
                ),
                const SizedBox(height: 12),
                Text('Players per team: $playersPerTeam', style: const TextStyle(fontWeight: FontWeight.w700)),
                Wrap(
                  spacing: 8,
                  children: [5, 7, 11].map((n) {
                    return ChoiceChip(
                      label: Text('${n}v$n'),
                      selected: playersPerTeam == n,
                      onSelected: (_) => setModal(() {
                        playersPerTeam = n;
                        wickets = n;
                      }),
                    );
                  }).toList(),
                ),
                Slider(
                  value: playersPerTeam.toDouble(),
                  min: 2,
                  max: 11,
                  divisions: 9,
                  onChanged: (v) => setModal(() => playersPerTeam = v.round()),
                ),
                Text('Overs: $overs  •  Wickets: $wickets'),
                Slider(
                  value: overs.toDouble(),
                  min: 1,
                  max: 20,
                  divisions: 19,
                  onChanged: (v) => setModal(() => overs = v.round()),
                ),
                Slider(
                  value: wickets.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  onChanged: (v) => setModal(() => wickets = v.round()),
                ),
                const Text(
                  'You will manually select the exact squad from players who join — players are never auto-picked.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create Room')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      final match = await widget.appState.createOnlineMatch(
        mode: GameMode.teamVTeam,
        totalOvers: overs,
        totalWickets: wickets,
        playersPerTeam: playersPerTeam,
        teamAId: widget.appState.myTeams.isNotEmpty ? widget.appState.myTeams.first.teamId : '',
        teamAName: teamACtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TeamMatchRoomScreen(
            appState: widget.appState,
            matchId: match.matchId,
          ),
        ),
      ).then((_) => _refreshTeamRooms(silent: false));
    } on FirestoreException catch (fe) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create team room: ${fe.friendlyMessage}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create team room: $e')),
        );
      }
    }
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
      try {
        await widget.appState.createTeam(
          name: nameCtrl.text.trim(),
          logoId: selectedLogo,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Team created! Share the invite code to recruit players.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not create team: $e')),
          );
        }
      }
    }
  }

  Future<void> _showCreateTeamTournamentDialog() async {
    final nameCtrl = TextEditingController();
    final rulesCtrl = TextEditingController(text: '5 overs per match, knockout semi-finals and final.');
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
                  initialValue: format,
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
      appBar: AppBar(
        title: const Text('Team vs Team'),
        actions: [
          IconButton(
            tooltip: 'Refresh team rooms',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshTeamRooms(silent: false),
          ),
        ],
      ),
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
                  'Manual captain squad selection (5v5, 7v7, 11v11), role assignment, team chat & tournaments.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          if (_roomError != null) ...[
            const SizedBox(height: 12),
            InfoBanner(
              message: _roomError!,
              icon: Icons.error_outline,
              color: AppColors.wicketRed,
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showCreateTeamMatchDialog,
            icon: const Icon(Icons.flash_on),
            label: const Text('Create Team Match Room (Manual Squad)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _showCreateTeamTournamentDialog,
            icon: const Icon(Icons.emoji_events),
            label: const Text('Create Team Tournament'),
          ),
          const SizedBox(height: 18),
          const Text(
            'AVAILABLE TEAM MATCH ROOMS',
            style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 13),
          ),
          const SizedBox(height: 8),
          if (_loadingRooms)
            const Center(child: Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator()))
          else if (_openTeamRooms.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No Rooms Available', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
              ),
            )
          else
            ..._openTeamRooms.map((m) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: AvatarBadge(avatarId: m.hostAvatarId, size: 42),
                    title: Text('${m.hostName} • ${m.playersPerTeam}v${m.playersPerTeam}'),
                    subtitle: Text('${m.totalOvers} ov • ${m.joinedPlayers.length} in pool • Code: ${m.inviteCode}'),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(minimumSize: const Size(74, 38)),
                      onPressed: () async {
                        await widget.appState.joinTeamMatchRoom(m);
                        if (!context.mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeamMatchRoomScreen(
                              appState: widget.appState,
                              matchId: m.matchId,
                            ),
                          ),
                        );
                      },
                      child: const Text('Join'),
                    ),
                  ),
                )),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'MY TEAMS',
                  style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 13),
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
