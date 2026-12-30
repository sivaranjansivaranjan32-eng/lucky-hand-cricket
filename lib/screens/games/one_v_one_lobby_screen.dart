import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/match_models.dart';
import '../../services/app_state.dart';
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
  int _overs = 2;
  int _wickets = 3;
  bool _busy = false;
  bool _searchedOnce = false;
  List<OnlineMatch> _openMatches = [];

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchOpponents() async {
    setState(() {
      _busy = true;
      _searchedOnce = true;
    });
    try {
      final list = await widget.appState.findWaitingMatches();
      if (mounted) setState(() => _openMatches = list);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Matchmaking search failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createMatch() async {
    setState(() => _busy = true);
    try {
      final match = await widget.appState.createOnlineMatch(
        mode: GameMode.oneVOne,
        totalOvers: _overs,
        totalWickets: _wickets,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineMatchScreen(
            appState: widget.appState,
            matchId: match.matchId,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create match: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinByCode() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid invite code.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final match = await widget.appState.findMatchByInviteCode(code);
      if (match == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No waiting match found for code "$code".')),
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
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not join match: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('One vs One Multiplayer')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const StadiumHeaderCard(
            child: Column(
              children: [
                Icon(Icons.people, size: 46, color: AppColors.trophyGold),
                SizedBox(height: 8),
                Text(
                  'Live Real-Time Hand Cricket',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 4),
                Text(
                  'Includes in-game chat, live scores, multilingual AI commentary, and instant voice switching.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Create Match & Invite Friend',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text('Overs: $_overs  •  Wickets: $_wickets'),
                  Slider(
                    value: _overs.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    onChanged: (v) => setState(() => _overs = v.round()),
                  ),
                  Slider(
                    value: _wickets.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    onChanged: (v) => setState(() => _wickets = v.round()),
                  ),
                  ElevatedButton.icon(
                    onPressed: _busy ? null : _createMatch,
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Create Online Room'),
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
                    'Join Friend by Invite Code',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _codeCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: '6-Character Invite Code',
                      hintText: 'e.g. AB7K9P',
                      prefixIcon: Icon(Icons.vpn_key),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _joinByCode,
                    icon: const Icon(Icons.login),
                    label: const Text('Join Match'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _busy ? null : _searchOpponents,
            icon: const Icon(Icons.search),
            label: const Text('Find Real Opponent'),
          ),
          const SizedBox(height: 12),
          if (_busy)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_searchedOnce && _openMatches.isEmpty)
            const InfoBanner(
              message:
                  'Matchmaking is searching — no real online opponents are waiting right now. '
                  'Create a room and share your invite code with a friend, or practice in Play with Computer mode!',
              icon: Icons.wifi_tethering,
              color: AppColors.boundaryBlue,
            )
          else
            ..._openMatches.map((m) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.sports_cricket, color: AppColors.trophyGold),
                    title: Text('${m.hostName} (${m.totalOvers} ov, ${m.totalWickets} wkts)'),
                    subtitle: Text('Code: ${m.inviteCode}'),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(minimumSize: const Size(74, 38)),
                      onPressed: () async {
                        await widget.appState.joinOnlineMatch(m);
                        if (!context.mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OnlineMatchScreen(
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
        ],
      ),
    );
  }
}
