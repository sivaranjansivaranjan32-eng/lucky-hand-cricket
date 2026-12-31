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
  late bool _sfxEnabled;
  late double _sfxVolume;
  late bool _audienceEnabled;
  late double _audienceVolume;
  late bool _vibrationEnabled;
  late TextEditingController _endpointCtrl;
  bool _saving = false;
  bool _testing = false;
  String _diagSummary = '';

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
    _speed = ps?.commentarySpeed ?? 0.50;
    _sfxEnabled = ps?.sfxEnabled ?? true;
    _sfxVolume = ps?.sfxVolume ?? 0.85;
    _audienceEnabled = ps?.audienceEnabled ?? true;
    _audienceVolume = ps?.audienceVolume ?? 0.45;
    _vibrationEnabled = ps?.vibrationEnabled ?? true;
    _endpointCtrl = TextEditingController(text: ps?.aiCommentaryEndpoint ?? '');
    _initDiagnostics();
  }

  Future<void> _initDiagnostics() async {
    await widget.appState.commentary.init();
    if (!mounted) return;
    final c = widget.appState.commentary;
    final installed = CommentaryLanguage.values
        .where(c.isLanguagePackInstalled)
        .map((e) => e.englishName)
        .join(', ');
    setState(() {
      _diagSummary =
          'TTS Engine: ${c.activeEngine.isEmpty ? "System Default" : c.activeEngine}\n'
          'Installed packs: ${installed.isEmpty ? "Fallback English (install voice packs in Android TTS settings)" : installed}';
    });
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

  Future<void> _previewVoice(CommentatorProfile c) async {
    widget.appState.commentary.volume = _volume;
    widget.appState.commentary.speechRate = _speed;
    final diag = await widget.appState.commentary.previewVoice(c);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${c.name}: ${diag.statusNote}')),
    );
  }

  Future<void> _testAllSoundChannels() async {
    setState(() => _testing = true);
    try {
      widget.appState.media.configure(
        sfxEnabled: _sfxEnabled,
        sfxVolume: _sfxVolume,
        audienceEnabled: _audienceEnabled,
        audienceVolume: _audienceVolume,
        vibrationEnabled: _vibrationEnabled,
      );
      await widget.appState.media.vibrate('boundary');
      await widget.appState.media.playBoundarySix(onlineCrowd: true);
      final first = CommentaryCatalog.byId(_selectedIds.first);
      await _previewVoice(first);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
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
        sfxEnabled: _sfxEnabled,
        sfxVolume: _sfxVolume,
        audienceEnabled: _audienceEnabled,
        audienceVolume: _audienceVolume,
        vibrationEnabled: _vibrationEnabled,
        aiCommentaryEndpoint: _endpointCtrl.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Commentary, sound effects, audience & vibration settings saved!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = CommentaryCatalog.forLanguage(_language);
    final selectedProfiles = _selectedIds.map(CommentaryCatalog.byId).toList();
    final langReady = widget.appState.commentary.isLanguagePackInstalled(_language);

    return Scaffold(
      appBar: AppBar(title: const Text('Commentary & Audio Settings')),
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
                const SizedBox(height: 4),
                Text(
                  langReady
                      ? '✅ Native ${_language.englishName} voice pack detected on this device.'
                      : '⚠️ ${_language.englishName} TTS pack not detected — English fallback active. Install in Android Settings → Text-to-speech output for native speech.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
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
          if (_diagSummary.isNotEmpty) ...[
            const SizedBox(height: 10),
            InfoBanner(
              message: _diagSummary,
              icon: Icons.record_voice_over,
              color: AppColors.boundaryBlue,
            ),
          ],
          const SizedBox(height: 14),
          Card(
            child: SwitchListTile(
              title: const Text('Enable Live Match Commentary'),
              subtitle: const Text(
                'Active in Computer Practice, One vs One, Team vs Team, and BCC Tournament matches',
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
          const SizedBox(height: 16),
          Text(
            'Select Commentators (${_selectedIds.length}/3)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...available.map((c) {
            final isSel = _selectedIds.contains(c.id);
            final diag = widget.appState.commentary.diagnostics[c.id];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: CheckboxListTile(
                value: isSel,
                onChanged: (_) => _toggleCommentator(c),
                title: Text(
                  '${c.name} (${c.genderLabel})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  diag == null ? c.style : '${c.style}\n${diag.statusNote}',
                ),
                secondary: IconButton(
                  tooltip: 'Test and preview ${c.name} voice',
                  icon: const Icon(Icons.play_circle_fill, color: AppColors.trophyGold, size: 32),
                  onPressed: () => _previewVoice(c),
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Separate Audio & Vibration Controls', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 10),
                  Text('Commentary Volume: ${(_volume * 100).round()}%'),
                  Slider(
                    value: _volume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    onChanged: (v) => setState(() => _volume = v),
                  ),
                  Text('Commentary Speed: ${_speed.toStringAsFixed(2)}x'),
                  Slider(
                    value: _speed,
                    min: 0.3,
                    max: 1.0,
                    divisions: 14,
                    onChanged: (v) => setState(() => _speed = v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Cricket Sound Effects (Bat, Ball, Wicket)'),
                    value: _sfxEnabled,
                    onChanged: (v) => setState(() => _sfxEnabled = v),
                  ),
                  Text('Cricket SFX Volume: ${(_sfxVolume * 100).round()}%'),
                  Slider(
                    value: _sfxVolume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    onChanged: (v) => setState(() => _sfxVolume = v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Online Audience & Stadium Cheering'),
                    value: _audienceEnabled,
                    onChanged: (v) => setState(() => _audienceEnabled = v),
                  ),
                  Text('Audience / Crowd Volume: ${(_audienceVolume * 100).round()}%'),
                  Slider(
                    value: _audienceVolume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    onChanged: (v) => setState(() => _audienceVolume = v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vibration Feedback (Bowling, Boundaries, Wickets)'),
                    value: _vibrationEnabled,
                    onChanged: (v) => setState(() => _vibrationEnabled = v),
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
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save),
            label: Text(_saving ? 'Saving...' : 'Save Audio & Commentary Settings'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _testing ? null : _testAllSoundChannels,
            icon: const Icon(Icons.volume_up),
            label: const Text('Test Sound, Crowd, Vibration & Voice'),
          ),
        ],
      ),
    );
  }
}
