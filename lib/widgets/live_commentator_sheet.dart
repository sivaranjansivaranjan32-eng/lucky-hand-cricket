import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../data/commentary_catalog.dart';
import '../models/commentary_models.dart';
import '../services/app_state.dart';

/// Live mid-match commentator switch sheet — replaces a commentator immediately
/// and broadcasts the transition announcement in the selected language without
/// restarting the ongoing match.
class LiveCommentatorSheet extends StatefulWidget {
  final AppState appState;
  final void Function(String announcement)? onSwitched;

  const LiveCommentatorSheet({
    super.key,
    required this.appState,
    this.onSwitched,
  });

  @override
  State<LiveCommentatorSheet> createState() => _LiveCommentatorSheetState();
}

class _LiveCommentatorSheetState extends State<LiveCommentatorSheet> {
  CommentatorProfile? _selectedOutgoing;

  @override
  void initState() {
    super.initState();
    final active = widget.appState.commentary.activeCommentators;
    if (active.isNotEmpty) _selectedOutgoing = active.first;
  }

  @override
  Widget build(BuildContext context) {
    final commentary = widget.appState.commentary;
    final lang = commentary.language;
    final active = commentary.activeCommentators;
    final all = CommentaryCatalog.forLanguage(lang);
    final activeIds = active.map((e) => e.id).toSet();
    final available = all.where((c) => !activeIds.contains(c.id)).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.mic, color: AppColors.trophyGold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Change Commentary Voice (Live)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(
              'Language: ${lang.englishName} (${lang.nativeName})',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 14),
            const Text(
              '1. Select current commentator to replace:',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: active.map((c) {
                final sel = _selectedOutgoing?.id == c.id;
                return ChoiceChip(
                  selected: sel,
                  label: Text('${c.name} (${c.genderLabel})'),
                  onSelected: (_) => setState(() => _selectedOutgoing = c),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              '2. Tap a replacement commentator to join live:',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: available.length,
                itemBuilder: (_, i) {
                  final incoming = available[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: incoming.gender == CommentaryGender.male
                            ? AppColors.boundaryBlue
                            : Colors.pinkAccent,
                        child: Text(
                          incoming.name[0],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: Text('${incoming.name} (${incoming.genderLabel})'),
                      subtitle: Text(incoming.style),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Preview ${incoming.name} voice',
                            icon: const Icon(Icons.volume_up),
                            onPressed: () => commentary.previewVoice(incoming),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(74, 38),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: _selectedOutgoing == null
                                ? null
                                : () async {
                                    final out = _selectedOutgoing!;
                                    final line = await commentary.switchCommentatorLive(
                                      outgoing: out,
                                      incoming: incoming,
                                    );
                                    final ps = widget.appState.privateSettings;
                                    if (ps != null) {
                                      await widget.appState.savePrivateSettings(
                                        ps.copyWith(selectedCommentators: commentary.selectedIds),
                                      );
                                    }
                                    widget.onSwitched?.call(line.text);
                                    if (context.mounted) Navigator.pop(context);
                                  },
                            child: const Text('Swap'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
