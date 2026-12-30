import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../data/commentary_catalog.dart';
import '../../models/commentary_models.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

class CommentarySettingsScreen extends StatefulWidget {
  final AppState appState;
  const CommentarySettingsScreen({super.key, required this.appState});

  @override
  State<CommentarySettingsScreen> createState() => _CommentarySettingsScreenState();
}

class _CommentarySettingsScreenState extends State<CommentarySettingsScreen> {
  late bool _enabled;
  late CommentaryLanguage _language;
  late List<String> _selectedIds;
  late double _volume;
  late double _speed;
  late TextEditingController _endpointCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ps = widget.appState.privateSettings;
    _enabled = ps?.commentaryEnabled ?? true;
    _language = CommentaryLanguage.fromCode(ps?.commentaryLanguage ?? 'ta');
    _selectedIds = List<String>.from(
      (ps?.selectedCommentators.isNotEmpty ?? false)
          ? ps!.selectedCommentators
          : CommentaryCatalog.defaultIdsForLanguage(_language),
    );
    _volume = ps?.commentaryVolume ?? 0.9;
    _speed = ps?.commentarySpeed ?? 0.52;
    _endpointCtrl = TextEditingController(text: ps?.aiCommentaryEndpoint ?? '');
  }

  @override
  void dispose() {
    _endpointCtrl.dispose();
    super.dispose();
  }

  void _changeLanguage(CommentaryLanguage lang) {
    setState(() {
      _language = lang;
      _selectedIds = CommentaryCatalog.defaultIdsForLanguage(lang);
    });
  }

  void _toggleCommentator(CommentatorProfile c) {
    setState(() {
      if (_selectedIds.contains(c.id)) {
        if (_selectedIds.length > 1) _selectedIds.remove(c.id);
      } else {
        if (_selectedIds.length >= 3) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You can select up to 3 commentators. Uncheck one first.'),
            ),
          );
          return;
        }
        _selectedIds.add(c.id);
      }
    });
  }

  Future<void> _save() async {
    final ps = widget.appState.privateSettings;
    if (ps == null) return;
    setState(() => _saving = true);
    await widget.appState.savePrivateSettings(
      ps.copyWith(
        commentaryEnabled: _enabled,
        commentaryLanguage: _language.code,
        selectedCommentators: _selectedIds.take(3).toList(),
        commentaryVolume: _volume,
        commentarySpeed: _speed,
        aiCommentaryEndpoint: _endpointCtrl.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Commentary settings saved as your default preferences!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = CommentaryCatalog.forLanguage(_language);
    final selectedProfiles = _selectedIds.map(CommentaryCatalog.byId).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Commentary Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          StadiumHeaderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected Language: ${_language.englishName} (${_language.nativeName})',
                  style: const TextStyle(
                    color: AppColors.trophyGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Selected Commentators (up to 3):',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: selectedProfiles
                      .map((c) => Chip(
                            label: Text('${c.name} (${c.genderLabel})'),
                            backgroundColor: Colors.black26,
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: const Text('Enable AI Commentary'),
              subtitle: const Text(
                'Active in One vs One, Team vs Team, and BCC Tournament matches',
              ),
              value: _enabled,
              onChanged: (v) => setState(() => _enabled = v),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Commentary Language',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: CommentaryLanguage.values.map((lang) {
              return ChoiceChip(
                selected: _language == lang,
                label: Text('${lang.englishName} • ${lang.nativeName}'),
                onSelected: (_) => _changeLanguage(lang),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Text(
            'Select Commentators (${_selectedIds.length}/3)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap Preview to hear each voice profile. Three defaults are auto-assigned.',
            style: TextStyle(color: Colors.white60, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          ...available.map((c) {
            final isSel = _selectedIds.contains(c.id);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: CheckboxListTile(
                value: isSel,
                onChanged: (_) => _toggleCommentator(c),
                title: Text(
                  '${c.name} (${c.genderLabel})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(c.style),
                secondary: IconButton(
                  tooltip: 'Preview ${c.name} voice',
                  icon: const Icon(Icons.play_circle_fill, color: AppColors.trophyGold, size: 30),
                  onPressed: () {
                    widget.appState.commentary.volume = _volume;
                    widget.appState.commentary.speechRate = _speed;
                    widget.appState.commentary.previewVoice(c);
                  },
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Commentary Volume: ${(_volume * 100).round()}%'),
                  Slider(
                    value: _volume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    onChanged: (v) => setState(() => _volume = v),
                  ),
                  const SizedBox(height: 8),
                  Text('Commentary Speed: ${_speed.toStringAsFixed(2)}x'),
                  Slider(
                    value: _speed,
                    min: 0.3,
                    max: 1.0,
                    divisions: 14,
                    onChanged: (v) => setState(() => _speed = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _endpointCtrl,
            decoration: const InputDecoration(
              labelText: 'Optional External AI Commentary Endpoint (HTTPS)',
              hintText: 'Leave blank to use built-in multilingual TTS broadcast engine',
              helperText: 'Accepts JSON POST {language, commentatorName, event, score} -> {text}',
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save),
            label: Text(_saving ? 'Saving...' : 'Save Commentary Preferences'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              final first = CommentaryCatalog.byId(_selectedIds.first);
              widget.appState.commentary.previewVoice(first);
            },
            icon: const Icon(Icons.volume_up),
            label: const Text('Preview Selected Voice'),
          ),
        ],
      ),
    );
  }
}
