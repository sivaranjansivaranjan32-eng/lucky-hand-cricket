import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../data/players_catalog.dart';
import '../../models/series_models.dart';
import '../../models/tournament_models.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// Manual Squad Management screen — users browse eligible players from
/// [PlayersCatalog], manually add/remove (never auto-selected), inspect
/// batting/bowling balance, assign Captain / Vice-Captain / WK, and save
/// reusable squads for BCCI Series & BCCI Tournament play.
class SquadManagementScreen extends StatefulWidget {
  final AppState appState;
  const SquadManagementScreen({super.key, required this.appState});

  @override
  State<SquadManagementScreen> createState() => _SquadManagementScreenState();
}

class _SquadManagementScreenState extends State<SquadManagementScreen> {
  Future<void> _openEditor([SavedSquad? existing]) async {
    final saved = await Navigator.push<SavedSquad>(
      context,
      MaterialPageRoute(
        builder: (_) => _SquadEditorScreen(
          appState: widget.appState,
          existing: existing,
        ),
      ),
    );
    if (saved != null && mounted) {
      await widget.appState.saveSquad(saved);
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Squad "${saved.name}" saved (${saved.playerIds.length} players).')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final squads = widget.appState.savedSquads;
    return Scaffold(
      appBar: AppBar(title: const Text('Squad Management')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const StadiumHeaderCard(
            child: Column(
              children: [
                Icon(Icons.groups, size: 46, color: AppColors.trophyGold),
                SizedBox(height: 8),
                Text(
                  'My Saved Cricket Squads',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 4),
                Text(
                  'Manually pick your players across Wicket Keepers, Batsmen, All-Rounders & Bowlers. '
                  'Assign Captain, Vice-Captain & reuse squads in BCCI Series.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
            label: const Text('Create New Squad (Manual Pick)'),
          ),
          const SizedBox(height: 20),
          if (squads.isEmpty)
            const InfoBanner(
              message: 'No saved squads yet. Tap "Create New Squad" to manually pick players and appoint your Captain.',
              icon: Icons.info_outline,
              color: AppColors.boundaryBlue,
            )
          else
            ...squads.map((sq) {
              final players = sq.playerIds
                  .map(PlayersCatalog.byId)
                  .whereType<CricketPlayer>()
                  .toList();
              final wk = players.where((p) => p.role == PlayerRole.wicketKeeper).length;
              final bat = players.where((p) => p.role == PlayerRole.batsman).length;
              final ar = players.where((p) => p.role == PlayerRole.allRounder).length;
              final bowl = players.where((p) => p.role == PlayerRole.bowler).length;
              final cap = PlayersCatalog.byId(sq.captainId)?.name ?? 'Not assigned';
              final country = PlayersCatalog.countryByCode(sq.countryCode);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(country.flagEmoji, style: const TextStyle(fontSize: 28)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sq.name,
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                                ),
                                Text(
                                  '${sq.countryName} • ${sq.playerIds.length} players • Captain: $cap',
                                  style: const TextStyle(color: AppColors.trophyGold, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit ${sq.name}',
                            icon: const Icon(Icons.edit, color: Colors.white70),
                            onPressed: () => _openEditor(sq),
                          ),
                          IconButton(
                            tooltip: 'Delete ${sq.name}',
                            icon: const Icon(Icons.delete_outline, color: AppColors.wicketRed),
                            onPressed: () async {
                              await widget.appState.deleteSquad(sq.id);
                              if (mounted) setState(() {});
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          Chip(label: Text('WK: $wk'), visualDensity: VisualDensity.compact),
                          Chip(label: Text('BAT: $bat'), visualDensity: VisualDensity.compact),
                          Chip(label: Text('AR: $ar'), visualDensity: VisualDensity.compact),
                          Chip(label: Text('BOWL: $bowl'), visualDensity: VisualDensity.compact),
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

class _SquadEditorScreen extends StatefulWidget {
  final AppState appState;
  final SavedSquad? existing;
  const _SquadEditorScreen({required this.appState, this.existing});

  @override
  State<_SquadEditorScreen> createState() => _SquadEditorScreenState();
}

class _SquadEditorScreenState extends State<_SquadEditorScreen> {
  late TextEditingController _nameCtrl;
  late String _countryCode;
  late Set<String> _selectedIds;
  String _captainId = '';
  String _viceCaptainId = '';
  String _wkId = '';

  static const int minPlayers = 5;
  static const int maxPlayers = 15;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _countryCode = e?.countryCode ?? 'IN';
    _selectedIds = e != null ? Set<String>.from(e.playerIds) : <String>{};
    _captainId = e?.captainId ?? '';
    _viceCaptainId = e?.viceCaptainId ?? '';
    _wkId = e?.wicketKeeperId ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _togglePlayer(CricketPlayer p) {
    setState(() {
      if (_selectedIds.contains(p.id)) {
        _selectedIds.remove(p.id);
        if (_captainId == p.id) _captainId = '';
        if (_viceCaptainId == p.id) _viceCaptainId = '';
        if (_wkId == p.id) _wkId = '';
      } else {
        if (_selectedIds.length >= maxPlayers) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Maximum $maxPlayers players per saved squad.')),
          );
          return;
        }
        _selectedIds.add(p.id);
      }
    });
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a squad name.')),
      );
      return;
    }
    if (_selectedIds.length < minPlayers) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please manually select at least $minPlayers players.')),
      );
      return;
    }
    if (_captainId.isEmpty || !_selectedIds.contains(_captainId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please appoint a Captain from your selected players.')),
      );
      return;
    }
    final country = PlayersCatalog.countryByCode(_countryCode);
    final sq = SavedSquad(
      id: widget.existing?.id ?? 'sq_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      countryCode: country.code,
      countryName: country.name,
      playerIds: _selectedIds.toList(),
      captainId: _captainId,
      viceCaptainId: _viceCaptainId,
      wicketKeeperId: _wkId,
      updatedAt: DateTime.now().toUtc(),
    );
    Navigator.pop(context, sq);
  }

  @override
  Widget build(BuildContext context) {
    final selectedPlayers = _selectedIds
        .map(PlayersCatalog.byId)
        .whereType<CricketPlayer>()
        .toList();
    final wk = selectedPlayers.where((p) => p.role == PlayerRole.wicketKeeper).length;
    final bat = selectedPlayers.where((p) => p.role == PlayerRole.batsman).length;
    final ar = selectedPlayers.where((p) => p.role == PlayerRole.allRounder).length;
    final bowl = selectedPlayers.where((p) => p.role == PlayerRole.bowler).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Build Squad' : 'Edit Squad'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text(
              'SAVE',
              style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Squad Name',
              hintText: 'e.g. India Challengers XI',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _countryCode,
            decoration: const InputDecoration(labelText: 'Select Country Pool'),
            items: PlayersCatalog.countries
                .map((c) => DropdownMenuItem(
                      value: c.code,
                      child: Text('${c.flagEmoji}  ${c.name}'),
                    ))
                .toList(),
            onChanged: (v) {
              if (v == null || v == _countryCode) return;
              setState(() {
                _countryCode = v;
                _selectedIds.clear();
                _captainId = '';
                _viceCaptainId = '';
                _wkId = '';
              });
            },
          ),
          const SizedBox(height: 12),
          InfoBanner(
            message:
                'Selected: ${_selectedIds.length}/$maxPlayers (min $minPlayers)  •  '
                'WK: $wk  |  BAT: $bat  |  AR: $ar  |  BOWL: $bowl\n'
                'Manual selection only — sample player profiles are clearly labelled.',
            icon: Icons.check_circle_outline,
            color: _selectedIds.length >= minPlayers ? AppColors.brightTurf : AppColors.trophyGold,
          ),
          if (selectedPlayers.isNotEmpty) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _selectedIds.contains(_captainId) ? _captainId : null,
              decoration: const InputDecoration(labelText: 'Appoint Captain (Required)'),
              items: selectedPlayers
                  .map((p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (${p.role.shortLabel})'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _captainId = v ?? ''),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _selectedIds.contains(_viceCaptainId) ? _viceCaptainId : null,
              decoration: const InputDecoration(labelText: 'Vice-Captain (Optional)'),
              items: selectedPlayers
                  .where((p) => p.id != _captainId)
                  .map((p) => DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (${p.role.shortLabel})'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _viceCaptainId = v ?? ''),
            ),
          ],
          const SizedBox(height: 16),
          ...PlayerRole.values.expand((role) {
            final players = PlayersCatalog.playersByCountryAndRole(_countryCode, role);
            return [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Text(
                  role.categoryTitle.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.trophyGold,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              ...players.map((p) {
                final sel = _selectedIds.contains(p.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: CheckboxListTile(
                    value: sel,
                    onChanged: (_) => _togglePlayer(p),
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${p.role.shortLabel} • Rating ${p.rating} • ${p.era}'),
                  ),
                );
              }),
            ];
          }),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Save Squad'),
          ),
        ],
      ),
    );
  }
}
