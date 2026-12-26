import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_item.dart';
import '../models/artifact_note.dart';
import '../services/audio_engine_service.dart';
import '../services/history_lookup_service.dart';
import '../services/sonification_service.dart';
import '../widgets/artifact_editorial_body.dart';
import '../widgets/glass_panel.dart';

/// Detail editorial page for reading an archived artifact's English history
/// while listening to its slow old-tone + reverb SoundFont soundtrack.
class ArtifactDetailScreen extends StatefulWidget {
  const ArtifactDetailScreen({
    super.key,
    required this.item,
    required this.audioEngine,
  });

  final ArtifactItem item;
  final AudioEngineService audioEngine;

  @override
  State<ArtifactDetailScreen> createState() => _ArtifactDetailScreenState();
}

class _ArtifactDetailScreenState extends State<ArtifactDetailScreen> {
  final SonificationService _sonification = SonificationService();

  static const Color _inkColor = Color(0xFF1E1813);

  late List<ArtifactNote> _notes;
  late PentatonicScale _scale;
  late ArtifactInstrument _instrument;
  late HistoricalRecord _history;

  bool _isPlaying = false;
  int _activeStep = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _notes = List<ArtifactNote>.from(widget.item.notes);
    _scale = widget.item.scale;
    _instrument = widget.item.instrument;
    _history = widget.item.history ?? HistoricalRecord.notKnown();
    _startPlayback();
  }

  @override
  void dispose() {
    _stopPlayback(silent: true);
    super.dispose();
  }

  Future<void> _startPlayback() async {
    await widget.audioEngine.init();
    if (!mounted || _notes.isEmpty) return;

    setState(() => _isPlaying = true);
    await widget.audioEngine.playArtifactNote(
      _notes[_activeStep],
      instrument: _instrument,
      channel: 0,
      stepIndex: _activeStep,
    );
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(milliseconds: AudioEngineService.fixedSlowStepMs),
      (_) async {
        if (!mounted || !_isPlaying || _notes.isEmpty) return;
        setState(() => _activeStep = (_activeStep + 1) % _notes.length);
        await widget.audioEngine.playArtifactNote(
          _notes[_activeStep],
          instrument: _instrument,
          channel: 0,
          stepIndex: _activeStep,
        );
      },
    );
  }

  Future<void> _stopPlayback({bool silent = false}) async {
    _timer?.cancel();
    _timer = null;
    await widget.audioEngine.stopAll();
    if (!silent && mounted) {
      setState(() => _isPlaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentNote =
        _notes.isNotEmpty && _activeStep < _notes.length
            ? _notes[_activeStep]
            : null;

    return Scaffold(
      backgroundColor: widget.item.editorial.backdropColor,
      body: Stack(
        children: [
          ArtifactEditorialBody(
            imagePath: widget.item.imagePath,
            notes: _notes,
            editorial: widget.item.editorial,
            activeStep: _activeStep,
            isPlaying: _isPlaying,
            selectedScale: _scale,
            selectedInstrument: _instrument,
            historyRecord: _history,
            isLoadingHistory: false,
            onTogglePlay: () {
              if (_isPlaying) {
                _stopPlayback();
              } else {
                _startPlayback();
              }
            },
            onChangeScale: (newScale) {
              setState(() {
                _scale = newScale;
                _notes = _sonification.remapNotesForScale(_notes, newScale);
              });
            },
            onChangeInstrument: (inst) async {
              setState(() => _instrument = inst);
              await widget.audioEngine.selectInstrument(inst, channel: 0);
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor:
                      const Color(0xFFF7EFE2).withValues(alpha: 0.85),
                  foregroundColor: _inkColor,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: GlassPanel(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                borderRadius: 16,
                opacity: 0.88,
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: currentNote?.dominantColor ?? _inkColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${_instrument.label} · ${currentNote?.displayLabel ?? '—'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _inkColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        if (_isPlaying) {
                          _stopPlayback();
                        } else {
                          _startPlayback();
                        }
                      },
                      icon: Icon(
                        _isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                        color: _inkColor,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
