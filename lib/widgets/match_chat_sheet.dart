import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/match_models.dart';
import '../services/app_state.dart';

class MatchChatSheet extends StatefulWidget {
  final AppState appState;
  final String parentPath; // e.g., 'matches/abc' or 'teams/xyz'
  final String title;
  final String? opponentUid;
  final String? matchId;

  const MatchChatSheet({
    super.key,
    required this.appState,
    required this.parentPath,
    required this.title,
    this.opponentUid,
    this.matchId,
  });

  @override
  State<MatchChatSheet> createState() => _MatchChatSheetState();
}

class _MatchChatSheetState extends State<MatchChatSheet> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  List<ChatMessage> _messages = [];
  bool _sending = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _load());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await widget.appState.fetchMessages(widget.parentPath);
      final blocked = widget.appState.privateSettings?.blockedUserIds ?? const [];
      if (!mounted) return;
      setState(() {
        _messages = list.where((m) => !blocked.contains(m.senderUid)).toList();
      });
    } catch (_) {}
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.appState.sendMessage(widget.parentPath, text);
      _ctrl.clear();
      await _load();
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send message: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showReportDialog() async {
    final oppUid = widget.opponentUid;
    if (oppUid == null || oppUid.isEmpty) return;
    final reasonCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Player'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for reporting',
            hintText: 'Abusive language, spam, etc.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
    if (submitted == true && reasonCtrl.text.trim().isNotEmpty) {
      final err = await widget.appState.reportUser(
        reportedUid: oppUid,
        matchId: widget.matchId ?? '',
        reason: reasonCtrl.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err ?? 'Player report submitted for review.')),
        );
      }
    }
  }

  Future<void> _confirmBlock() async {
    final oppUid = widget.opponentUid;
    if (oppUid == null || oppUid.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Block Player?'),
        content: const Text('Messages from this player will be hidden in your chat.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.appState.blockUser(oppUid);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Player blocked.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = widget.appState.session?.uid ?? '';
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  const Icon(Icons.chat_bubble, color: AppColors.trophyGold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  if (widget.opponentUid != null && widget.opponentUid!.isNotEmpty)
                    PopupMenuButton<String>(
                      tooltip: 'Chat safety options',
                      onSelected: (v) {
                        if (v == 'report') _showReportDialog();
                        if (v == 'block') _confirmBlock();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'report', child: Text('Report Opponent')),
                        PopupMenuItem(value: 'block', child: Text('Block Opponent')),
                      ],
                    ),
                  IconButton(
                    tooltip: 'Close chat',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _messages.isEmpty
                  ? const Center(
                      child: Text(
                        'No messages yet. Say hello to start chatting!',
                        style: TextStyle(color: Colors.white60),
                      ),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(14),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final msg = _messages[i];
                        final isMe = msg.senderUid == myUid;
                        return Align(
                          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                          child: Semantics(
                            label: '${msg.senderName} says: ${msg.text}',
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.72,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? AppColors.stadiumEmerald
                                    : AppColors.cardSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isMe
                                      ? AppColors.trophyGold.withValues(alpha: 0.4)
                                      : Colors.white12,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    msg.senderName,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.trophyGold,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(msg.text, style: const TextStyle(color: Colors.white)),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      maxLength: 500,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'Type a message...',
                        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.trophyGold,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(48, 48),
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
}
