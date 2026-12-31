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
  late TextEditingController _geminiKeyCtrl;
  bool _obscureKey = true;
  bool _saving = false;
  bool _testingGemini = false;
  bool _testingChannels = false;
  String _diagSummary = '';
  String _geminiTestResult = '';
  String _geminiSampleText = '';
  bool? _geminiTestOk;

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
    _audienceVolume = ps?.audienceVolume ?? 0.55;
    _vibrationEnabled = ps?.vibrationEnabled ?? true;
    _endpointCtrl = TextEditingController(text: ps?.aiCommentaryEndpoint ?? '');
    _geminiKeyCtrl = TextEditingController(text: widget.appState.commentary.geminiApiKey);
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
          'Fallback TTS Engine: ${c.activeEngine.isEmpty ? "System Default" : c.activeEngine}\n'
          'Fallback packs installed: ${installed.isEmpty ? "English fallback" : installed}';
    });
  }

  @override
  void dispose() {
    _endpointCtrl.dispose();
    _geminiKeyCtrl.dispose();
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

  void _applyTempMediaConfig() {
    widget.appState.media.configure(
      sfxEnabled: _sfxEnabled,
      sfxVolume: _sfxVolume,
      audienceEnabled: _audienceEnabled,
      audienceVolume: _audienceVolume,
      vibrationEnabled: _vibrationEnabled,
    );
  }

  Future<void> _previewVoice(CommentatorProfile c) async {
    widget.appState.commentary.volume = _volume;
    widget.appState.commentary.speechRate = _speed;
    widget.appState.commentary.setGeminiApiKey(_geminiKeyCtrl.text.trim());
    final diag = await widget.appState.commentary.previewVoice(c);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${c.name}: ${diag.statusNote}')),
    );
  }

  Future<void> _testGeminiLive() async {
    setState(() {
      _testingGemini = true;
      _geminiTestResult = 'Calling Gemini API (text + expressive voice WAV)...';
      _geminiSampleText = '';
      _geminiTestOk = null;
    });
    try {
      await widget.appState.saveGeminiApiKey(_geminiKeyCtrl.text.trim());
      widget.appState.commentary.volume = _volume;
      widget.appState.commentary.speechRate = _speed;
      final first = CommentaryCatalog.byId(_selectedIds.first);
      final res = await widget.appState.commentary.testGeminiCommentator(first);
      if (!mounted) return;
      setState(() {
        _geminiTestOk = res.ok;
        _geminiTestResult = res.message;
        _geminiSampleText = res.sampleText;
      });
    } finally {
      if (mounted) setState(() => _testingGemini = false);
    }
  }

  Future<void> _testAllSoundChannels() async {
    setState(() => _testingChannels = true);
    try {
      _applyTempMediaConfig();
      await widget.appState.media.vibrate('boundary');
      await widget.appState.media.playDeliverySequence(
        eventKey: 'preview_all_${DateTime.now().millisecondsSinceEpoch}',
        batterPick: 6,
        bowlerPick: 4,
        runs: 6,
        isWicket: false,
        isSpecialFive: false,
        consecutiveBoundaries: 2,
        isPressure: true,
      );
      final first = CommentaryCatalog.byId(_selectedIds.first);
      await _previewVoice(first);
    } finally {
      if (mounted) setState(() => _testingChannels = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.appState.saveGeminiApiKey(_geminiKeyCtrl.text.trim());
    _applyTempMediaConfig();
    final ps = widget.appState.privateSettings;
    if (ps != null) {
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
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Gemini AI commentary, cricket SFX, audience & vibration settings saved!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = CommentaryCatalog.forLanguage(_language);
    final selectedProfiles = _selectedIds.map(CommentaryCatalog.byId).toList();
    final hasKey = _geminiKeyCtrl.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Commentary & Audio Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          StadiumHeaderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      hasKey ? Icons.auto_awesome : Icons.record_voice_over,
                      color: hasKey ? AppColors.brightTurf : AppColors.trophyGold,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasKey
                            ? 'GEMINI AI MODE READY'
                            : 'FALLBACK TTS ACTIVE (Add Gemini Key Below)',
                        style: TextStyle(
                          color: hasKey ? AppColors.brightTurf : AppColors.trophyGold,
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Language: ${_language.englishName} (${_language.nativeName})',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: selectedProfiles
                      .map((c) => Chip(
                            label: Text('${c.name} • ${c.geminiVoiceName}'),
                            backgroundColor: Colors.black26,
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome, color: AppColors.trophyGold, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Gemini API (Situation-Aware AI Voice)',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Powers live context-aware commentary (score, pressure, streaks, New Year/festivals) '
                    'and expressive distinct AI voices via gemini-2.5-flash + Gemini TTS. '
                    'Your key is stored ONLY locally on this phone — never uploaded or shared.',
                    style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.35),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _geminiKeyCtrl,
                    obscureText: _obscureKey,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key (AIza...)',
                      hintText: 'Paste key from Google AI Studio',
                      suffixIcon: IconButton(
                        tooltip: _obscureKey ? 'Show key' : 'Hide key',
                        icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _testingGemini ? null : _testGeminiLive,
                          icon: Icon(_testingGemini ? Icons.hourglass_top : Icons.play_arrow),
                          label: Text(_testingGemini ? 'Testing Gemini...' : 'Test Gemini Voice'),
                        ),
                      ),
                      if (hasKey) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Clear saved Gemini key',
                          icon: const Icon(Icons.delete_outline, color: AppColors.wicketRed),
                          onPressed: () async {
                            _geminiKeyCtrl.clear();
                            await widget.appState.saveGeminiApiKey('');
                            if (mounted) setState(() => _geminiTestResult = '');
                          },
                        ),
                      ],
                    ],
                  ),
                  if (_geminiTestResult.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    InfoBanner(
                      message: _geminiSampleText.isEmpty
                          ? _geminiTestResult
                          : '$_geminiTestResult\n"$_geminiSampleText"',
                      icon: _geminiTestOk == true ? Icons.check_circle : Icons.info_outline,
                      color: _geminiTestOk == true
                          ? AppColors.brightTurf
                          : (_geminiTestOk == false ? AppColors.wicketRed : AppColors.trophyGold),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_diagSummary.isNotEmpty) ...[
            const SizedBox(height: 10),
            InfoBanner(
              message: _diagSummary,
              icon: Icons.info_outline,
              color: AppColors.boundaryBlue,
            ),
          ],
          const SizedBox(height: 14),
          Card(
            child: SwitchListTile(
              title: const Text('Enable Live Match Commentary'),
              subtitle: const Text(
                'Active in Computer One vs One, BCCI Series, BCCI Tournament, Online 1v1 & Team matches',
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
                  '${c.name} (${c.genderLabel}) • ${c.geminiVoiceName}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  diag == null
                      ? '${c.style}\nGemini Voice: ${c.geminiVoiceName}'
                      : '${c.style}\n${diag.statusNote}',
                ),
                secondary: IconButton(
                  tooltip: 'Preview ${c.name} voice',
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
                  const Text(
                    'Independent Audio Channels & Vibration',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  Text('1. AI Commentary Volume: ${(_volume * 100).round()}%'),
                  Slider(
                    value: _volume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    onChanged: (v) => setState(() => _volume = v),
                  ),
                  Text('Fallback TTS Speed: ${_speed.toStringAsFixed(2)}x'),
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
                    title: const Text('2. Cricket Bat & Ball Sound Effects'),
                    subtitle: const Text('Distinct SFX for Six, Four, Clean, Weak, Edge, Defense, Missed, Stumps & Catch'),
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
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ('Six', 'shot_six_power'),
                      ('Four', 'shot_four_crisp'),
                      ('Clean', 'shot_clean_hit'),
                      ('5 Bonus', 'shot_special_five'),
                      ('Edge', 'shot_edge'),
                      ('Weak', 'shot_weak_mistimed'),
                      ('Defense', 'shot_defense'),
                      ('Missed', 'shot_missed'),
                      ('Stumps', 'wicket_stumps'),
                      ('Catch', 'catch_taken'),
                      ('Coin Flip', 'coin_flip'),
                    ].map((pair) {
                      return ActionChip(
                        label: Text(pair.$1, style: const TextStyle(fontSize: 11.5)),
                        onPressed: () {
                          _applyTempMediaConfig();
                          widget.appState.media.playSfxPreview(pair.$2);
                        },
                      );
                    }).toList(),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('3. Stadium Audience Sounds (Non-Verbal)'),
                    subtitle: const Text('Real crowd reactions for Four, Six, Wicket & Consecutive Boundary roar'),
                    value: _audienceEnabled,
                    onChanged: (v) => setState(() => _audienceEnabled = v),
                  ),
                  Text('Stadium Crowd Volume: ${(_audienceVolume * 100).round()}%'),
                  Slider(
                    value: _audienceVolume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    onChanged: (v) => setState(() => _audienceVolume = v),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ('Four Applause', 'crowd_four'),
                      ('Six Roar', 'crowd_six'),
                      ('Consecutive Excitement', 'crowd_excited'),
                      ('Wicket Crowd', 'crowd_wicket'),
                      ('Appeal', 'crowd_appeal'),
                    ].map((pair) {
                      return ActionChip(
                        label: Text(pair.$1, style: const TextStyle(fontSize: 11.5)),
                        onPressed: () {
                          _applyTempMediaConfig();
                          widget.appState.media.playCrowdPreview(pair.$2);
                        },
                      );
                    }).toList(),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vibration Feedback (Coin Toss, Bowling, Boundaries, Wickets)'),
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
              labelText: 'Optional External AI Proxy Endpoint (HTTPS)',
              hintText: 'Only used when Gemini API key above is empty',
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
            onPressed: _testingChannels ? null : _testAllSoundChannels,
            icon: const Icon(Icons.volume_up),
            label: const Text('Test Bat Six + Crowd + Vibration + Voice'),
          ),
        ],
      ),
    );
  }
}
