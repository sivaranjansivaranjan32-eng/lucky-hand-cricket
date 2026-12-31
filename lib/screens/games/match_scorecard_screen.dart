import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../../config/app_theme.dart';
import '../../services/app_state.dart';
import '../../services/match_awards.dart';
import '../../widgets/common_widgets.dart';

class MatchScorecardScreen extends StatefulWidget {
  final AppState appState;
  final MatchScorecard scorecard;

  const MatchScorecardScreen({
    super.key,
    required this.appState,
    required this.scorecard,
  });

  @override
  State<MatchScorecardScreen> createState() => _MatchScorecardScreenState();
}

class _MatchScorecardScreenState extends State<MatchScorecardScreen> {
  final GlobalKey _captureKey = GlobalKey();
  bool _busy = false;

  Future<Uint8List> _capturePngBytes() async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final boundary = _captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) throw Exception('Scorecard image view is not ready.');
    final img = await boundary.toImage(pixelRatio: 2.5);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw Exception('Could not encode scorecard PNG.');
    return data.buffer.asUint8List();
  }

  Future<Uint8List?> _loadLogoBytes() async {
    try {
      final bd = await rootBundle.load('assets/images/app_logo.png');
      return bd.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  String _safeBaseName() =>
      'Lucky-Hand-Cricket-Scorecard-${widget.scorecard.matchId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}';

  Future<void> _downloadPng() async {
    setState(() => _busy = true);
    try {
      final bytes = await _capturePngBytes();
      final saved = await widget.appState.media.saveFileToDownloads(
        fileName: '${_safeBaseName()}.png',
        mimeType: 'image/png',
        bytes: bytes,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scorecard image saved to $saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save scorecard PNG: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePng() async {
    setState(() => _busy = true);
    try {
      final bytes = await _capturePngBytes();
      await widget.appState.media.shareFile(
        fileName: '${_safeBaseName()}.png',
        mimeType: 'image/png',
        bytes: bytes,
        text: widget.scorecard.toPlainTextSummary(),
        subject: 'Lucky Hand Cricket — ${widget.scorecard.title}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share scorecard: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadPdf() async {
    setState(() => _busy = true);
    try {
      final logo = await _loadLogoBytes();
      final pdfBytes = await widget.appState.media.generateScorecardPdf(
        title: 'Lucky Hand Cricket',
        subtitle: '${widget.scorecard.title} • ${widget.scorecard.modeLabel}',
        lines: widget.scorecard.toPdfLines(),
        logoBytes: logo,
      );
      final saved = await widget.appState.media.saveFileToDownloads(
        fileName: '${_safeBaseName()}.pdf',
        mimeType: 'application/pdf',
        bytes: pdfBytes,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF scorecard saved to $saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save PDF scorecard: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadSummaryTxt() async {
    setState(() => _busy = true);
    try {
      final bytes = Uint8List.fromList(utf8.encode(widget.scorecard.toPlainTextSummary()));
      final saved = await widget.appState.media.saveFileToDownloads(
        fileName: '${_safeBaseName()}-Summary.txt',
        mimeType: 'text/plain',
        bytes: bytes,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Match summary saved to $saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save summary: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareSummaryText() async {
    try {
      await widget.appState.media.shareText(
        text: widget.scorecard.toPlainTextSummary(),
        subject: 'Lucky Hand Cricket — ${widget.scorecard.resultSummary}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share summary: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sc = widget.scorecard;
    final potm = sc.playerOfTheMatch;
    final myUid = widget.appState.session?.uid ?? '';
    final myBadges = sc.badgesByUid[myUid] ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Complete Match Scorecard')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            RepaintBoundary(
              key: _captureKey,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.trophyGold, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'LUCKY HAND CRICKET',
                                style: TextStyle(
                                  color: AppColors.trophyGold,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                sc.title,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                              ),
                              Text(
                                sc.modeLabel,
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: Colors.white24),
                    Row(
                      children: [
                        Expanded(
                          child: _TeamScoreBox(
                            name: sc.teamAName,
                            runs: sc.teamARuns,
                            wickets: sc.teamAWickets,
                            overs: sc.teamAOvers,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('VS', style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900)),
                        ),
                        Expanded(
                          child: _TeamScoreBox(
                            name: sc.teamBName,
                            runs: sc.teamBRuns,
                            wickets: sc.teamBWickets,
                            overs: sc.teamBOvers,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.brightTurf.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.brightTurf.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        sc.resultSummary,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    if (potm != null) ...[
                      const SizedBox(height: 14),
                      Semantics(
                        label: 'Player of the Match: ${potm.player.name}. ${potm.reason}',
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.trophyGold.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.trophyGold),
                          ),
                          child: Row(
                            children: [
                              AvatarBadge(avatarId: potm.player.avatarId, size: 52),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '🏅 PLAYER OF THE MATCH',
                                      style: TextStyle(
                                        color: AppColors.trophyGold,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      potm.player.name,
                                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                                    ),
                                    Text(
                                      'Bat: ${potm.player.runs} (${potm.player.ballsFaced}b, ${potm.player.fours}x4, ${potm.player.sixes}x6)  •  Bowl: ${potm.player.wickets}/${potm.player.runsConceded}',
                                      style: const TextStyle(fontSize: 12, color: Colors.white),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      potm.reason,
                                      style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'BATTING SCORECARD',
                      style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    _ScoreHeaderRow(cols: const ['Player', 'R', 'B', '4s', '6s', 'SR']),
                    ...sc.playerStats.map(
                      (p) => _ScoreDataRow(
                        name: p.name,
                        values: [
                          '${p.runs}',
                          '${p.ballsFaced}',
                          '${p.fours}',
                          '${p.sixes}',
                          p.strikeRate.toStringAsFixed(0),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'BOWLING SCORECARD',
                      style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    _ScoreHeaderRow(cols: const ['Bowler', 'O', 'R', 'W', 'Econ']),
                    ...sc.playerStats
                        .where((p) => p.ballsBowled > 0 || p.wickets > 0)
                        .map(
                          (p) => _ScoreDataRow(
                            name: p.name,
                            values: [
                              p.oversBowled,
                              '${p.runsConceded}',
                              '${p.wickets}',
                              p.economyRate.toStringAsFixed(1),
                            ],
                          ),
                        ),
                    if (sc.fallOfWickets.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'FALL OF WICKETS',
                        style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 12.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sc.fallOfWickets.map((f) => 'Inn ${f.innings}: ${f.format()}').join('  •  '),
                        style: const TextStyle(fontSize: 12, color: Colors.white70, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (myBadges.isNotEmpty) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BADGES EARNED IN THIS MATCH',
                        style: TextStyle(color: AppColors.trophyGold, fontWeight: FontWeight.w900, fontSize: 12.5),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: myBadges
                            .map((b) => Chip(
                                  label: Text('${RewardBadge.emojiMap[b] ?? '🏅'} $b'),
                                  backgroundColor: AppColors.darkSurface,
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Download & Share Scorecard',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _downloadPng,
                    icon: const Icon(Icons.download),
                    label: const Text('Download Scorecard'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.boundaryBlue),
                    onPressed: _busy ? null : _sharePng,
                    icon: const Icon(Icons.share),
                    label: const Text('Share Scorecard'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _downloadPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Save PDF'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _downloadSummaryTxt,
                    icon: const Icon(Icons.description),
                    label: const Text('Download Summary'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : _shareSummaryText,
              icon: const Icon(Icons.message),
              label: const Text('Share Match Summary (WhatsApp / Text)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamScoreBox extends StatelessWidget {
  final String name;
  final int runs;
  final int wickets;
  final String overs;

  const _TeamScoreBox({
    required this.name,
    required this.runs,
    required this.wickets,
    required this.overs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 4),
          Text('$runs/$wickets', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.trophyGold)),
          Text('($overs ov)', style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
        ],
      ),
    );
  }
}

class _ScoreHeaderRow extends StatelessWidget {
  final List<String> cols;
  const _ScoreHeaderRow({required this.cols});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(6)),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(cols.first, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5))),
          ...cols.skip(1).map((c) => Expanded(child: Text(c, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)))),
        ],
      ),
    );
  }
}

class _ScoreDataRow extends StatelessWidget {
  final String name;
  final List<String> values;
  const _ScoreDataRow({required this.name, required this.values});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
          ...values.map((v) => Expanded(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12.5, color: Colors.white70)))),
        ],
      ),
    );
  }
}
