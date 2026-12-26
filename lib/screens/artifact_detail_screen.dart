import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_item.dart';
import '../models/artifact_note.dart';
import '../services/audio_engine_service.dart';
import '../services/sonification_service.dart';
import '../widgets/artifact_editorial_body.dart';
import '../widgets/glass_panel.dart';

/// Halaman detail editorial untuk membaca cerita artefak dari Arsip
/// sambil mendengarkan musik pentatoniknya.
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

  late List<ArtifactNote> _notes;
  late PentatonicScale _scale;
  PlaybackTempo _tempo = PlaybackTempo.medium;
  bool _isPlaying = false;
  int _activeStep = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _notes = List<ArtifactNote>.from(widget.item.notes);
    _scale = widget.item.scale;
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
    await widget.audioEngine.playArtifactNote(_notes[_activeStep], channel: 0);
    _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(milliseconds: _tempo.intervalMs), (_) async {
      if (!mounted || !_isPlaying || _notes.isEmpty) return;
      setState(() => _activeStep = (_activeStep + 1) % _notes.length);
      await widget.audioEngine
          .playArtifactNote(_notes[_activeStep], channel: 0);
    });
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
            selectedTempo: _tempo,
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
            onChangeTempo: (newTempo) {
              setState(() => _tempo = newTempo);
              if (_isPlaying) _restartTimer();
            },
          ),

          // Tombol kembali di pojok kiri atas (aman dari notch/status bar).
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.45),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
          ),

          // Mini-player melayang di bagian bawah saat membaca.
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
                opacity: 0.16,
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: currentNote?.dominantColor ?? Colors.white54,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${widget.item.name} · ${currentNote?.displayLabel ?? '—'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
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
                        color: Colors.white,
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
