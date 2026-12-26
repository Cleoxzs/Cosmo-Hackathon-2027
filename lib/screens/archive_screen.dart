import 'dart:async';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_item.dart';
import '../services/archive_store.dart';
import '../services/audio_engine_service.dart';
import '../widgets/glass_panel.dart';
import 'artifact_detail_screen.dart';

/// Second tab: Community Archive in antique parchment style with Mix / Layer support.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({
    super.key,
    required this.audioEngine,
    required this.archiveStore,
  });

  final AudioEngineService audioEngine;
  final ArchiveStore archiveStore;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  static const Color _inkColor = Color(0xFF1E1813);
  static const Color _sepiaColor = Color(0xFF6D5236);

  String? _playingSingleId;
  bool _isPlayingMix = false;
  int _stepIndex = 0;
  Timer? _timer;

  @override
  void dispose() {
    _stopAll(silent: true);
    super.dispose();
  }

  Future<void> _openDetail(ArtifactItem item) async {
    await _stopAll();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ArtifactDetailScreen(
          item: item,
          audioEngine: widget.audioEngine,
        ),
      ),
    );
  }

  Future<void> _togglePreview(ArtifactItem item) async {
    if (_playingSingleId == item.id) {
      await _stopAll();
      return;
    }

    await _stopAll();
    await widget.audioEngine.init();
    if (!mounted) return;

    setState(() {
      _playingSingleId = item.id;
      _stepIndex = 0;
    });

    await _playSingleStep(item);
    _timer = Timer.periodic(
        const Duration(milliseconds: AudioEngineService.fixedSlowStepMs),
        (_) async {
      if (!mounted || _playingSingleId != item.id) return;
      setState(() {
        _stepIndex = (_stepIndex + 1) % item.notes.length;
      });
      await _playSingleStep(item);
    });
  }

  Future<void> _playSingleStep(ArtifactItem item) async {
    if (item.notes.isEmpty) return;
    final note = item.notes[_stepIndex % item.notes.length];
    await widget.audioEngine.playArtifactNote(
      note,
      instrument: item.instrument,
      channel: 0,
    );
  }

  Future<void> _toggleMixPlay(List<ArtifactItem> selectedItems) async {
    if (selectedItems.length != 2) return;
    if (_isPlayingMix) {
      await _stopAll();
      return;
    }

    await _stopAll();
    await widget.audioEngine.init();
    if (!mounted) return;

    setState(() {
      _isPlayingMix = true;
      _stepIndex = 0;
    });

    await _playMixStep(selectedItems[0], selectedItems[1]);
    _timer = Timer.periodic(
        const Duration(milliseconds: AudioEngineService.fixedSlowStepMs),
        (_) async {
      if (!mounted || !_isPlayingMix) return;
      setState(() {
        _stepIndex++;
      });
      await _playMixStep(selectedItems[0], selectedItems[1]);
    });
  }

  Future<void> _playMixStep(ArtifactItem first, ArtifactItem second) async {
    if (first.notes.isNotEmpty) {
      final n1 = first.notes[_stepIndex % first.notes.length];
      await widget.audioEngine.playArtifactNote(
        n1,
        instrument: first.instrument,
        channel: 0,
      );
    }
    if (second.notes.isNotEmpty) {
      final n2 = second.notes[_stepIndex % second.notes.length];
      await widget.audioEngine.playArtifactNote(
        n2,
        instrument: second.instrument,
        channel: 1,
      );
    }
  }

  Future<void> _stopAll({bool silent = false}) async {
    _timer?.cancel();
    _timer = null;
    await widget.audioEngine.stopAll();
    if (!silent && mounted) {
      setState(() {
        _playingSingleId = null;
        _isPlayingMix = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: widget.archiveStore,
        builder: (context, _) {
          final items = widget.archiveStore.items;
          final mixItems = widget.archiveStore.selectedMixItems;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: Row(
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Historical Archive',
                          style: TextStyle(
                            color: _inkColor,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tap a card to read history, or check 2 to Mix instruments',
                          style: TextStyle(
                            color: _sepiaColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      '${items.length} items',
                      style: const TextStyle(
                        color: _sepiaColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (mixItems.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                  child: GlassPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.layers_rounded,
                          color: _inkColor,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            mixItems.length == 2
                                ? 'Mix: ${mixItems[0].name} + ${mixItems[1].name}'
                                : 'Select 1 more artifact to Mix (${mixItems.length}/2)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _inkColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (mixItems.length == 2)
                          ElevatedButton(
                            onPressed: () => _toggleMixPlay(mixItems),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _inkColor,
                              foregroundColor: const Color(0xFFF6EDE0),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              _isPlayingMix ? 'Stop Mix' : 'Play Mix',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        else
                          TextButton(
                            onPressed: () {
                              _stopAll();
                              widget.archiveStore.clearMixSelection();
                            },
                            child: const Text(
                              'Reset',
                              style: TextStyle(
                                color: _sepiaColor,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isPlayingThis = _playingSingleId == item.id;
                    final isChecked =
                        widget.archiveStore.isSelectedForMix(item.id);

                    return _ArtifactCard(
                      item: item,
                      isPlaying: isPlayingThis,
                      isCheckedForMix: isChecked,
                      onOpenDetail: () => _openDetail(item),
                      onToggleMix: () {
                        if (_isPlayingMix) {
                          _stopAll();
                        }
                        widget.archiveStore.toggleMixSelection(item.id);
                      },
                      onTogglePreview: () => _togglePreview(item),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ArtifactCard extends StatelessWidget {
  const _ArtifactCard({
    required this.item,
    required this.isPlaying,
    required this.isCheckedForMix,
    required this.onOpenDetail,
    required this.onToggleMix,
    required this.onTogglePreview,
  });

  final ArtifactItem item;
  final bool isPlaying;
  final bool isCheckedForMix;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleMix;
  final VoidCallback onTogglePreview;

  static const Color _inkColor = Color(0xFF1E1813);
  static const Color _sepiaColor = Color(0xFF6D5236);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEADBC3),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onOpenDetail,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCheckedForMix
                  ? _inkColor
                  : _sepiaColor.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: isCheckedForMix,
                onChanged: (_) => onToggleMix(),
                activeColor: _inkColor,
                checkColor: const Color(0xFFF6EDE0),
                side: BorderSide(color: _sepiaColor.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: item.imagePath != null
                      ? Image.file(
                          File(item.imagePath!),
                          fit: BoxFit.cover,
                        )
                      : Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                item.accentColor,
                                item.accentColor.withValues(alpha: 0.45),
                              ],
                            ),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_mosaic_outlined,
                            color: Color(0xFFF7EFE2),
                            size: 22,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _inkColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _TagChip(label: item.category),
                        _TagChip(label: item.instrument.label),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: onTogglePreview,
                tooltip: 'Play Preview',
                style: IconButton.styleFrom(
                  backgroundColor: isPlaying
                      ? _inkColor
                      : _sepiaColor.withValues(alpha: 0.16),
                  foregroundColor:
                      isPlaying ? const Color(0xFFF6EDE0) : _inkColor,
                ),
                icon: Icon(
                  isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF7EFE2).withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF6D5236),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
