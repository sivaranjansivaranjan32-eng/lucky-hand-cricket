import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../data/players_catalog.dart';
import '../../models/tournament_models.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import 'tournament_dashboard_screen.dart';

/// Complete 7-step BCC Tournament Creation Wizard:
/// 1. Tournament Name
/// 2. Tournament Format (90 Overs, 2000s, 2010s, 2020s)
/// 3. Searchable Country Selection with flags
/// 4. Players by Category in strict order: WK, Batsmen, All-Rounders, Bowlers
/// 5. Intelligent Squad Validation (2 WK, 8 BAT, 1 AR, 3 BOWL)
/// 6. Captain Selection
/// 7. Final Confirmation Summary
class BccWizardScreen extends StatefulWidget {
  final AppState appState;
  const BccWizardScreen({super.key, required this.appState});

  @override
  State<BccWizardScreen> createState() => _BccWizardScreenState();
}

class _BccWizardScreenState extends State<BccWizardScreen> {
  final _nameCtrl = TextEditingController();
  final _countrySearchCtrl = TextEditingController();
  final BccSquadRules _rules = const BccSquadRules(
    wicketKeepers: 2,
    batsmen: 8,
    allRounders: 1,
    bowlers: 3,
  );

  int _step = 0; // 0..5 mapped to 7 logical stages (steps 4 & 5 combined live + explicit validation gate)
  String _selectedFormat = BccTournament.defaultFormats.first;
  CricketCountry _selectedCountry = PlayersCatalog.countries.first;
  final Set<String> _selectedPlayerIds = {};
  String? _captainPlayerId;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _countrySearchCtrl.dispose();
    super.dispose();
  }

  List<CricketPlayer> get _selectedPlayers => _selectedPlayerIds
      .map(PlayersCatalog.byId)
      .whereType<CricketPlayer>()
      .toList();

  SquadValidationResult get _validation => _rules.validate(_selectedPlayers);

  void _announceStep(String text) {
    widget.appState.accessibility.announce(context, text);
  }

  void _nextStep() {
    if (_step == 0 && _nameCtrl.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a tournament name (at least 2 characters).')),
      );
      return;
    }
    if (_step == 3) {
      final v = _validation;
      if (!v.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.wicketRed,
            content: Text('${v.headline} ${v.message}'),
          ),
        );
        _announceStep('${v.headline} ${v.message}');
        return;
      }
      if (_captainPlayerId == null || !_selectedPlayerIds.contains(_captainPlayerId)) {
        _captainPlayerId = _selectedPlayerIds.first;
      }
    }
    if (_step == 4 && _captainPlayerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a captain from your squad.')),
      );
      return;
    }
    if (_step < 5) {
      setState(() => _step++);
      _announceStep('Step ${_step + 1} of 6.');
    }
  }

  Future<void> _confirmTournament() async {
    setState(() => _saving = true);
    try {
      final s = widget.appState.session!;
      final captain = PlayersCatalog.byId(_captainPlayerId ?? '');
      final rivalCountries = PlayersCatalog.countries
          .where((c) => c.code != _selectedCountry.code)
          .take(3)
          .toList();

      final teams = [
        TournamentTeamEntry(
          id: 'user_${_selectedCountry.code}',
          name: '${_selectedCountry.name} (${_nameCtrl.text.trim()})',
          countryCode: _selectedCountry.code,
          flagEmoji: _selectedCountry.flagEmoji,
          captainName: captain?.name ?? 'Captain',
          isUserTeam: true,
        ),
        ...rivalCountries.map((c) => TournamentTeamEntry(
              id: 'ai_${c.code}',
              name: '${c.name} Legends',
              countryCode: c.code,
              flagEmoji: c.flagEmoji,
              captainName: '${c.name} Skipper',
            )),
      ];

      // Round-robin group fixtures
      final fixtures = <TournamentFixture>[];
      int idx = 1;
      for (int i = 0; i < teams.length; i++) {
        for (int j = i + 1; j < teams.length; j++) {
          fixtures.add(TournamentFixture(
            id: 'fx_$idx',
            stage: 'Group',
            teamA: teams[i].name,
            teamB: teams[j].name,
          ));
          idx++;
        }
      }

      final standings = teams.map((t) => TournamentStanding(teamName: t.name)).toList();
      final now = DateTime.now().toUtc();
      final tournament = BccTournament(
        tournamentId: 'bcc_${DateTime.now().millisecondsSinceEpoch}',
        ownerUid: s.uid,
        type: 'bcc',
        name: _nameCtrl.text.trim(),
        format: _selectedFormat,
        countryCode: _selectedCountry.code,
        countryName: _selectedCountry.name,
        squadPlayerIds: _selectedPlayerIds.toList(),
        captainPlayerId: _captainPlayerId ?? '',
        rulesSummary:
            'BCC $_selectedFormat • Squad: 2 WK, 8 BAT, 1 AR, 3 BOWL • Group Stage + Semi-Finals + Final',
        status: 'group',
        teams: teams,
        fixtures: fixtures,
        standings: standings,
        participantUids: [s.uid],
        createdAt: now,
        updatedAt: now,
      );

      await widget.appState.saveTournament(tournament);
      _announceStep('BCC Tournament ${tournament.name} confirmed and saved!');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TournamentDashboardScreen(
            appState: widget.appState,
            tournament: tournament,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save tournament: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = [
      'Tournament Name',
      'Select Format',
      'Select Country',
      'Select Squad & Validate',
      'Select Captain',
      'Final Confirmation',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('BCC Setup: ${labels[_step]}'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_step + 1) / 6,
              backgroundColor: Colors.white12,
              color: AppColors.trophyGold,
              minHeight: 5,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  Text(
                    'Step ${_step + 1} of 6: ${labels[_step]}',
                    style: const TextStyle(
                      color: AppColors.trophyGold,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (_step) {
                0 => _buildStepName(),
                1 => _buildStepFormat(),
                2 => _buildStepCountry(),
                3 => _buildStepSquad(),
                4 => _buildStepCaptain(),
                _ => _buildStepConfirm(),
              },
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: _step == 5
                  ? Column(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _saving ? null : _confirmTournament,
                          icon: const Icon(Icons.check_circle),
                          label: Text(_saving ? 'Saving...' : 'Confirm Tournament'),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => setState(() => _step = 3),
                                child: const Text('Edit Squad'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        if (_step > 0) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() => _step--),
                              child: const Text('Back'),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: (_step == 3 && !_validation.isValid)
                                ? null
                                : _nextStep,
                            child: const Text('Next'),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepName() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const StadiumHeaderCard(
          child: Column(
            children: [
              Text('🏆', style: TextStyle(fontSize: 42)),
              SizedBox(height: 8),
              Text(
                'STEP 1: Tournament Name',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              SizedBox(height: 6),
              Text(
                'Enter a custom name for your BCC Tournament.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _nameCtrl,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Tournament Name',
            hintText: 'e.g. Chennai Champions Trophy 2026',
            prefixIcon: Icon(Icons.emoji_events),
          ),
        ),
      ],
    );
  }

  Widget _buildStepFormat() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'STEP 2: Select Tournament Format',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text(
          'Formats are configurable so new eras and rules can be added anytime.',
          style: TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 16),
        ...BccTournament.defaultFormats.map((fmt) {
          final sel = _selectedFormat == fmt;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: RadioListTile<String>(
              value: fmt,
              groupValue: _selectedFormat,
              onChanged: (v) => setState(() => _selectedFormat = v!),
              title: Text(fmt, style: TextStyle(fontSize: 18, fontWeight: sel ? FontWeight.w900 : FontWeight.w700)),
              subtitle: Text(
                fmt == '90 Overs'
                    ? 'Classic endurance hand cricket showdown'
                    : 'Featured $fmt cricket tournament edition',
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStepCountry() {
    final query = _countrySearchCtrl.text.trim().toLowerCase();
    final filtered = PlayersCatalog.countries
        .where((c) => c.name.toLowerCase().contains(query))
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: TextField(
            controller: _countrySearchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search Country',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final c = filtered[i];
              final sel = _selectedCountry.code == c.code;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                color: sel ? AppColors.stadiumEmerald.withValues(alpha: 0.45) : null,
                child: ListTile(
                  leading: Text(c.flagEmoji, style: const TextStyle(fontSize: 30)),
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  trailing: sel
                      ? const Icon(Icons.check_circle, color: AppColors.trophyGold)
                      : null,
                  onTap: () {
                    setState(() {
                      if (_selectedCountry.code != c.code) {
                        _selectedCountry = c;
                        _selectedPlayerIds.clear();
                        _captainPlayerId = null;
                      }
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStepSquad() {
    final v = _validation;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      children: [
        InfoBanner(
          message:
              '${v.headline} ${v.message}\n'
              'Required: WK ${_rules.wicketKeepers}, BAT ${_rules.batsmen}, '
              'AR ${_rules.allRounders}, BOWL ${_rules.bowlers} '
              '(Selected: ${_selectedPlayerIds.length}/${_rules.total})',
          icon: v.isValid ? Icons.check_circle : Icons.warning_amber,
          color: v.isValid ? AppColors.brightTurf : AppColors.trophyGold,
        ),
        const SizedBox(height: 6),
        const Text(
          'Note: Bundled players are marked (Sample) so they are clearly distinguished from verified live API player feeds.',
          style: TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 12),
        // Strictly ordered: 1. Wicket Keepers, 2. Batsmen, 3. All-Rounders, 4. Bowlers
        for (final role in PlayerRole.values) ...[
          _buildRoleSection(role, v.counts[role] ?? 0, _rules.requiredFor(role)),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildRoleSection(PlayerRole role, int current, int requiredCount) {
    final players = PlayersCatalog.playersByCountryAndRole(_selectedCountry.code, role);
    final ok = current == requiredCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                role.categoryTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: AppColors.trophyGold,
                ),
              ),
            ),
            Chip(
              label: Text('$current / $requiredCount'),
              backgroundColor: ok
                  ? AppColors.brightTurf.withValues(alpha: 0.25)
                  : AppColors.wicketRed.withValues(alpha: 0.25),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...players.map((p) {
          final sel = _selectedPlayerIds.contains(p.id);
          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: CheckboxListTile(
              value: sel,
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    _selectedPlayerIds.add(p.id);
                  } else {
                    _selectedPlayerIds.remove(p.id);
                    if (_captainPlayerId == p.id) _captainPlayerId = null;
                  }
                });
              },
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${p.role.shortLabel} • ${p.countryName} • Rating ${p.rating}\n${p.summary}'),
              isThreeLine: true,
              secondary: CircleAvatar(
                backgroundColor: AppColors.pitchGreen,
                child: Text(
                  p.role.shortLabel,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStepCaptain() {
    final selected = _selectedPlayers;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'STEP 6: Choose Your Squad Captain',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text('Select one captain from your validated 14-player squad.', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 12),
        ...selected.map((p) {
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: RadioListTile<String>(
              value: p.id,
              groupValue: _captainPlayerId,
              onChanged: (v) => setState(() => _captainPlayerId = v),
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${p.role.categoryTitle} • Rating ${p.rating}'),
              secondary: _captainPlayerId == p.id
                  ? const CircleAvatar(
                      backgroundColor: AppColors.trophyGold,
                      child: Text('C', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
                    )
                  : null,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStepConfirm() {
    final selected = _selectedPlayers;
    final captain = PlayersCatalog.byId(_captainPlayerId ?? '');
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        StadiumHeaderCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _nameCtrl.text.trim(),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                'Format: $_selectedFormat  •  Country: ${_selectedCountry.flagEmoji} ${_selectedCountry.name}',
                style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Captain: ${captain?.name ?? "None"}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final role in PlayerRole.values) ...[
          Text(
            role.categoryTitle,
            style: const TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 15),
          ),
          const SizedBox(height: 4),
          ...selected.where((p) => p.role == role).map(
                (p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '• ${p.name}${p.id == _captainPlayerId ? " (C)" : ""}',
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
