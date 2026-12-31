import 'dart:async';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';
import 'online_match_screen.dart';

class OneVOneLobbyScreen extends StatefulWidget {
  final AppState appState;
  const OneVOneLobbyScreen({super.key, required this.appState});

  @override
  State<OneVOneLobbyScreen> createState() => _OneVOneLobbyScreenState();
}

class _OneVOneLobbyScreenState extends State<OneVOneLobbyScreen> {
  final _codeCtrl = TextEditingController();
  Timer? _roomPollTimer;
  int _overs = 5;
  int _wickets = 2;
  bool _creating = false;
  bool _loadingRooms = true;
  String? _roomError;
  String _lastSeenRoomIds = '';
  List<OnlineMatch> _openMatches = [];

  @override
  void initState() {
    super.initState();
    _refreshRooms(silent: false);
    _roomPollTimer = Timer.periodic(
      const Duration(milliseconds: 2500),
      (_) => _refreshRooms(silent: true),
    );
  }

  @override
  void dispose() {
    _roomPollTimer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshRooms({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loadingRooms = true);
    try {
      final list = await widget.appState.findWaitingMatches(modeFilter: 'one_v_one');
      if (!mounted) return;
      final sig = list.map((e) => e.matchId).join(',');
      if (silent && sig != _lastSeenRoomIds && list.isNotEmpty) {
        final newest = list.first;
        widget.appState.accessibility.announce(
          context,
          '${newest.hostName} created a ${newest.totalOvers} over room.',
        );
      }
      _lastSeenRoomIds = sig;
      setState(() {
        _openMatches = list;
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
        _roomError = 'Could not load rooms: $e';
        _loadingRooms = false;
      });
    }
  }

  Future<void> _createMatch() async {
    setState(() {
      _creating = true;
      _roomError = null;
    });
    try {
      final match = await widget.appState.createOnlineMatch(
        mode: GameMode.oneVOne,
        totalOvers: _overs,
        totalWickets: _wickets,
        playersPerTeam: 1,
      );
      if (!mounted) return;
      await widget.appState.accessibility.announce(
        context,
        'Room created by ${match.hostName}. ${match.totalOvers} overs, ${match.totalWickets} wickets. Room code ${match.inviteCode}. Waiting for opponent.',
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineMatchScreen(
            appState: widget.appState,
            matchId: match.matchId,
          ),
        ),
      ).then((_) => _refreshRooms(silent: false));
    } on FirestoreException catch (fe) {
      if (mounted) {
        setState(() => _roomError = fe.friendlyMessage);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create room: ${fe.friendlyMessage}')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _roomError = e.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create room: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _joinRoom(OnlineMatch m) async {
    setState(() => _creating = true);
    try {
      await widget.appState.joinOnlineMatch(m);
      await widget.appState.media.playRoomJoin();
      if (!mounted) return;
      widget.appState.accessibility.announce(
        context,
        'Joined ${m.hostName}\'s room. Waiting for host to start the match.',
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineMatchScreen(
            appState: widget.appState,
            matchId: m.matchId,
          ),
        ),
      ).then((_) => _refreshRooms(silent: false));
    } on FirestoreException catch (fe) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not join room: ${fe.friendlyMessage}')),
        );
        _refreshRooms(silent: false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not join room: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _joinByCode() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid room invite code.')),
      );
      return;
    }
    setState(() => _creating = true);
    try {
      final match = await widget.appState.findMatchByInviteCode(code);
      if (match == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No open room found for code "$code".')),
          );
        }
        return;
      }
      if (match.status == 'waiting' && match.hostUid != widget.appState.session?.uid) {
        await widget.appState.joinOnlineMatch(match);
      }
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineMatchScreen(
            appState: widget.appState,
            matchId: match.matchId,
          ),
        ),
      ).then((_) => _refreshRooms(silent: false));
    } on FirestoreException catch (fe) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not join room: ${fe.friendlyMessage}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not join room: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hostName = widget.appState.profile?.displayName ?? 'Player';
    return Scaffold(
      appBar: AppBar(
        title: const Text('One vs One Multiplayer'),
        actions: [
          IconButton(
            tooltip: 'Refresh available rooms',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshRooms(silent: false),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshRooms(silent: false),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const StadiumHeaderCard(
              child: Column(
                children: [
                  Icon(Icons.people, size: 44, color: AppColors.trophyGold),
                  SizedBox(height: 8),
                  Text(
                    'Live Real-Time Hand Cricket',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Numbers 0, 1, 2, 3, 4, 6 • Bowler 6 vs Batter 0 = 5 runs • Live stadium crowd, chat & commentary.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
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
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create Room (Host: $hostName)',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text('Match: $_overs Overs  •  Wickets: $_wickets'),
                    Slider(
                      value: _overs.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      label: '$_overs overs',
                      onChanged: (v) => setState(() => _overs = v.round()),
                    ),
                    Slider(
                      value: _wickets.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      label: '$_wickets wickets',
                      onChanged: (v) => setState(() => _wickets = v.round()),
                    ),
                    Semantics(
                      button: true,
                      label: 'Create online room as $hostName with $_overs overs and $_wickets wickets',
                      child: ElevatedButton.icon(
                        onPressed: _creating ? null : _createMatch,
                        icon: _creating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add_circle_outline),
                        label: const Text('Create Online Room'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Join by Room Code',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Room Invite Code',
                        hintText: 'e.g. AB7K9P3X',
                        prefixIcon: Icon(Icons.vpn_key),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _creating ? null : _joinByCode,
                      icon: const Icon(Icons.login),
                      label: const Text('Join Match by Code'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'AVAILABLE ONLINE ROOMS',
                    style: TextStyle(
                      color: AppColors.trophyGold,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  'Live • ${_openMatches.length}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_loadingRooms)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_openMatches.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Icon(Icons.meeting_room_outlined, size: 36, color: Colors.white38),
                      SizedBox(height: 8),
                      Text(
                        'No Rooms Available',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Create a room above and share your Room ID, or pull down to refresh. Live rooms created by real players appear here automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._openMatches.map((m) => Semantics(
                    container: true,
                    label:
                        'Room created by ${m.hostName}. Match: ${m.totalOvers} overs, ${m.totalWickets} wickets. Slots ${m.participantIds.length} of 2. Status: ${m.statusLabel}. Room ID ${m.inviteCode}.',
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AvatarBadge(avatarId: m.hostAvatarId, size: 46),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Room created by ${m.hostName}',
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Match: ${m.totalOvers} Overs  •  Wickets: ${m.totalWickets}',
                                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text('Status: ${m.statusLabel}'),
                                ),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text('Slots: ${m.participantIds.length}/2'),
                                ),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text('Room ID: ${m.inviteCode}'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: Semantics(
                                button: true,
                                label: 'Join room created by ${m.hostName}',
                                child: ElevatedButton.icon(
                                  onPressed: _creating ? null : () => _joinRoom(m),
                                  icon: const Icon(Icons.login),
                                  label: const Text('Join Room'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
