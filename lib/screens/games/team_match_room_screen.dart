import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_chat_sheet.dart';
import 'online_match_screen.dart';

/// Team Match Room with manual captain squad selection (NOT first-come-first-served).
/// Eligible joined participants sit in the waiting pool until the authorized host/captain
/// manually selects the exact squad size (e.g. 5 or 11), assigns roles, and confirms.
class TeamMatchRoomScreen extends StatefulWidget {
  final AppState appState;
  final String matchId;

  const TeamMatchRoomScreen({
    super.key,
    required this.appState,
    required this.matchId,
  });

  @override
  State<TeamMatchRoomScreen> createState() => _TeamMatchRoomScreenState();
}

class _TeamMatchRoomScreenState extends State<TeamMatchRoomScreen> {
  OnlineMatch? _match;
  Timer? _pollTimer;
  bool _saving = false;
  final Set<String> _draftTeamAUids = {};
  final Set<String> _draftTeamBUids = {};
  final Map<String, String> _draftRoles = {};
  String _draftCaptainAUid = '';
  String _draftCaptainBUid = '';
  bool _draftLoaded = false;

  String get _myUid => widget.appState.session?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _sync();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 2000), (_) => _sync());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _sync() async {
    try {
      final m = await widget.appState.fetchMatch(widget.matchId);
      if (!mounted || m == null) return;
      final isHost = m.hostUid == _myUid;
      if (!_draftLoaded) {
        _draftTeamAUids.addAll(m.selectedTeamAUids);
        _draftTeamBUids.addAll(m.selectedTeamBUids);
        for (final p in m.joinedPlayers) {
          _draftRoles[p.uid] = p.role;
        }
        _draftCaptainAUid = m.captainAUid.isNotEmpty ? m.captainAUid : m.hostUid;
        _draftCaptainBUid = m.captainBUid;
        _draftLoaded = true;
      } else if (!isHost) {
        // Non-captains always reflect the confirmed server squad read-only
        _draftTeamAUids
          ..clear()
          ..addAll(m.selectedTeamAUids);
        _draftTeamBUids
          ..clear()
          ..addAll(m.selectedTeamBUids);
        _draftCaptainAUid = m.captainAUid;
        _draftCaptainBUid = m.captainBUid;
      }
      setState(() => _match = m);

      if (m.status == 'toss' || m.status == 'innings1' || m.status == 'innings2') {
        _pollTimer?.cancel();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OnlineMatchScreen(
              appState: widget.appState,
              matchId: m.matchId,
            ),
          ),
        );
      }
    } catch (_) {}
  }

  void _togglePlayer(RoomParticipant p, String targetTeam, int maxSize) {
    final m = _match;
    if (m == null) return;
    if (m.hostUid != _myUid) return; // Unauthorized users cannot modify squad
    if (m.squadConfirmedA) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Squad is already confirmed. Unlock to edit.')),
      );
      return;
    }

    setState(() {
      if (targetTeam == 'A') {
        if (_draftTeamAUids.contains(p.uid)) {
          _draftTeamAUids.remove(p.uid);
        } else {
          if (_draftTeamAUids.length >= maxSize) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Team A squad limit reached ($maxSize/$maxSize).')),
            );
            return;
          }
          _draftTeamBUids.remove(p.uid);
          _draftTeamAUids.add(p.uid);
        }
      } else {
        if (_draftTeamBUids.contains(p.uid)) {
          _draftTeamBUids.remove(p.uid);
        } else {
          if (_draftTeamBUids.length >= maxSize) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Team B squad limit reached ($maxSize/$maxSize).')),
            );
            return;
          }
          _draftTeamAUids.remove(p.uid);
          _draftTeamBUids.add(p.uid);
        }
      }
    });
    widget.appState.accessibility.announce(
      context,
      '${p.name} updated. Team A selected ${_draftTeamAUids.length} of $maxSize.',
    );
  }

  Future<void> _saveSquad({required bool confirm}) async {
    final m = _match;
    if (m == null) return;
    if (confirm && _draftTeamAUids.length != m.playersPerTeam) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Select exactly ${m.playersPerTeam} player(s) for Batting/Team A before confirming (currently ${_draftTeamAUids.length}).',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final updatedParticipants = m.joinedPlayers.map((p) {
        final team = _draftTeamAUids.contains(p.uid)
            ? 'A'
            : (_draftTeamBUids.contains(p.uid) ? 'B' : '');
        final role = p.uid == _draftCaptainAUid || p.uid == _draftCaptainBUid
            ? 'Captain'
            : (_draftRoles[p.uid] ?? 'Player');
        return RoomParticipant(
          uid: p.uid,
          name: p.name,
          avatarId: p.avatarId,
          team: team,
          role: role,
        );
      }).toList();

      final updated = await widget.appState.updateTeamMatchSquad(
        match: m,
        selectedTeamAUids: _draftTeamAUids.toList(),
        selectedTeamBUids: _draftTeamBUids.toList(),
        updatedParticipants: updatedParticipants,
        captainAUid: _draftCaptainAUid.isEmpty ? m.hostUid : _draftCaptainAUid,
        captainBUid: _draftCaptainBUid,
        squadConfirmedA: confirm,
        squadConfirmedB: confirm && _draftTeamBUids.isNotEmpty,
      );
      if (mounted) {
        setState(() => _match = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(confirm ? 'Squad confirmed and locked!' : 'Squad selection saved.'),
          ),
        );
        widget.appState.accessibility.announce(
          context,
          confirm
              ? 'Squad confirmed with ${_draftTeamAUids.length} players. Ready to start match.'
              : 'Squad selection saved.',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update squad: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _startMatch() async {
    final m = _match;
    if (m == null) return;
    setState(() => _saving = true);
    try {
      await widget.appState.startMatchByHost(m);
      await widget.appState.media.playMatchStart();
      await _sync();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start match: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _match;
    if (m == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Team Match Room')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isHost = m.hostUid == _myUid;
    final canEdit = isHost && !m.squadConfirmedA;

    return Scaffold(
      appBar: AppBar(
        title: Text('${m.playersPerTeam}v${m.playersPerTeam} Team Room'),
        actions: [
          IconButton(
            tooltip: 'Open room chat',
            icon: const Icon(Icons.chat),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: AppColors.darkSurface,
              builder: (_) => MatchChatSheet(
                appState: widget.appState,
                parentPath: 'matches/${m.matchId}',
                title: 'Team Room Chat',
                matchId: m.matchId,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          StadiumHeaderCard(
            child: Column(
              children: [
                Text(
                  m.squadConfirmedA ? 'SQUAD CONFIRMED' : 'MANUAL SQUAD SELECTION',
                  style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  '${m.teamAName.isEmpty ? "Team A" : m.teamAName} vs ${m.teamBName.isEmpty ? "Challengers XI" : m.teamBName}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  '${m.totalOvers} Overs • ${m.totalWickets} Wickets • ${m.playersPerTeam} per team',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                ActionChip(
                  avatar: const Icon(Icons.copy, size: 16),
                  label: Text('Room Code: ${m.inviteCode}'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: m.inviteCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Team Room code copied!')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Team A (Batting)',
                  value: '${_draftTeamAUids.length} / ${m.playersPerTeam}',
                  icon: Icons.sports_cricket,
                  accentColor: AppColors.brightTurf,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Team B (Bowling)',
                  value: '${_draftTeamBUids.length} / ${m.playersPerTeam}',
                  icon: Icons.sports_baseball,
                  accentColor: AppColors.boundaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InfoBanner(
            message: isHost
                ? 'Manually select your squad from the joined participants below. Players are never auto-selected by join order.'
                : (m.squadConfirmedA
                    ? 'The captain has confirmed the final squads (read-only view).'
                    : 'Waiting for the captain (${m.hostName}) to manually select and confirm the final squad.'),
            icon: isHost ? Icons.verified_user : Icons.hourglass_top,
            color: AppColors.boundaryBlue,
          ),
          const SizedBox(height: 14),
          Text(
            'ELIGIBLE JOINED PARTICIPANTS (${m.joinedPlayers.length})',
            style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 13),
          ),
          const SizedBox(height: 8),
          ...m.joinedPlayers.map((p) {
            final inA = _draftTeamAUids.contains(p.uid);
            final inB = _draftTeamBUids.contains(p.uid);
            final isCap = p.uid == _draftCaptainAUid || p.uid == _draftCaptainBUid;
            final role = isCap ? 'Captain' : (_draftRoles[p.uid] ?? p.role);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AvatarBadge(avatarId: p.avatarId, size: 42),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${p.name}${isCap ? " (C)" : ""}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              Text(
                                'Role: $role • ${inA ? "Team A (Bat)" : (inB ? "Team B (Bowl)" : "Unselected Pool")}',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (canEdit) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: const Text('Team A'),
                            selected: inA,
                            onSelected: (_) => _togglePlayer(p, 'A', m.playersPerTeam),
                          ),
                          ChoiceChip(
                            label: const Text('Team B'),
                            selected: inB,
                            onSelected: (_) => _togglePlayer(p, 'B', m.playersPerTeam),
                          ),
                          DropdownButton<String>(
                            value: const ['Captain', 'Vice-Captain', 'Wicket Keeper', 'Player'].contains(role)
                                ? role
                                : 'Player',
                            underline: const SizedBox.shrink(),
                            items: const ['Captain', 'Vice-Captain', 'Wicket Keeper', 'Player']
                                .map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 12.5))))
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                _draftRoles[p.uid] = v;
                                if (v == 'Captain') {
                                  if (inB) {
                                    _draftCaptainBUid = p.uid;
                                  } else {
                                    _draftCaptainAUid = p.uid;
                                  }
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          if (isHost) ...[
            const SizedBox(height: 14),
            if (!m.squadConfirmedA) ...[
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _saveSquad(confirm: false),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save Draft Selection'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _saving ? null : () => _saveSquad(confirm: true),
                icon: const Icon(Icons.check_circle),
                label: Text('Confirm Final Squad (${_draftTeamAUids.length}/${m.playersPerTeam})'),
              ),
            ] else ...[
              ElevatedButton.icon(
                onPressed: _saving ? null : _startMatch,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Team Match'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
