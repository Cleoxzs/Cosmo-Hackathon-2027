import 'dart:async';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../models/artifact_item.dart';
import '../models/artifact_note.dart';
import '../services/archive_store.dart';
import '../services/audio_engine_service.dart';
import '../services/sonification_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/scanner_preview.dart';

/// Halaman utama: memotret/memilih gambar artefak dan memutarnya sebagai musik ambient.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.audioEngine,
    required this.archiveStore,
  });

  final AudioEngineService audioEngine;
  final ArchiveStore archiveStore;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final SonificationService _sonification = SonificationService();

  String? _imagePath;
  List<ArtifactNote> _notes = [];
  PentatonicScale _selectedScale = PentatonicScale.cMajor;
  PlaybackTempo _selectedTempo = PlaybackTempo.medium;

  bool _isAnalyzing = false;
  bool _isPlaying = false;
  int _activeStep = -1;
  Timer? _stepTimer;

  @override
  void dispose() {
    _stopPlayback(silent: true);
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    await _stopPlayback();
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() {
        _isAnalyzing = true;
        _imagePath = picked.path;
        _activeStep = -1;
      });

      final bytes = await File(picked.path).readAsBytes();
      final result = await _sonification.analyzeImageBytes(bytes);

      if (!mounted) return;
      setState(() {
        _notes = result.notes;
        _selectedScale = result.detectedScale;
        _activeStep = 0;
        _isAnalyzing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showSnack('Gagal memproses gambar: $e');
    }
  }

  void _loadDemoPattern() {
    _stopPlayback();
    final demoNotes = SonificationService.generateDummyNotes(
      scale: _selectedScale,
      baseColor: const Color(0xFF7D6B5D),
      seed: DateTime.now().millisecond,
    );
    setState(() {
      _imagePath = null;
      _notes = demoNotes;
      _activeStep = 0;
    });
  }

  void _changeScale(PentatonicScale newScale) {
    if (_selectedScale == newScale) return;
    setState(() {
      _selectedScale = newScale;
      if (_notes.isNotEmpty) {
        _notes = _sonification.remapNotesForScale(_notes, newScale);
      }
    });
  }

  void _changeTempo(PlaybackTempo tempo) {
    if (_selectedTempo == tempo) return;
    setState(() => _selectedTempo = tempo);
    if (_isPlaying) {
      _restartTimer();
    }
  }

  Future<void> _togglePlayStop() async {
    if (_notes.isEmpty) {
      _showSnack('Pilih foto artefak atau muat contoh terlebih dahulu.');
      return;
    }
    if (_isPlaying) {
      await _stopPlayback();
    } else {
      await _startPlayback();
    }
  }

  Future<void> _startPlayback() async {
    await widget.audioEngine.init();
    if (!mounted) return;

    setState(() {
      _isPlaying = true;
      if (_activeStep < 0 || _activeStep >= _notes.length) {
        _activeStep = 0;
      }
    });

    await _playCurrentStep();
    _restartTimer();
  }

  void _restartTimer() {
    _stepTimer?.cancel();
    _stepTimer = Timer.periodic(
      Duration(milliseconds: _selectedTempo.intervalMs),
      (_) async {
        if (!mounted || !_isPlaying || _notes.isEmpty) return;
        setState(() {
          _activeStep = (_activeStep + 1) % _notes.length;
        });
        await _playCurrentStep();
      },
    );
  }

  Future<void> _playCurrentStep() async {
    if (_activeStep < 0 || _activeStep >= _notes.length) return;
    await widget.audioEngine.playArtifactNote(_notes[_activeStep], channel: 0);
  }

  Future<void> _stopPlayback({bool silent = false}) async {
    _stepTimer?.cancel();
    _stepTimer = null;
    await widget.audioEngine.stopAll();
    if (!silent && mounted) {
      setState(() => _isPlaying = false);
    }
  }

  Future<void> _openSaveDialog() async {
    if (_notes.isEmpty) {
      _showSnack('Belum ada hasil pindai artefak untuk disimpan.');
      return;
    }

    final nameController = TextEditingController();
    String selectedCategory = artifactCategories.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF161616),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              ),
              title: const Text(
                'Simpan ke Arsip',
                style: TextStyle(color: Colors.white, fontSize: 17),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Nama artefak (mis. Vas Tiongkok)',
                      hintStyle:
                          TextStyle(color: Colors.white.withValues(alpha: 0.35)),
                      filled: true,
                      fillColor: const Color(0xFF0D0D0D),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Kategori',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: artifactCategories.map((cat) {
                      final active = selectedCategory == cat;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: active,
                        onSelected: (_) {
                          setDialogState(() => selectedCategory = cat);
                        },
                        selectedColor: Colors.white,
                        backgroundColor: const Color(0xFF0D0D0D),
                        labelStyle: TextStyle(
                          color: active ? Colors.black : Colors.white70,
                          fontSize: 12,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) {
      final rawName = nameController.text.trim();
      final item = ArtifactItem(
        id: 'art-${DateTime.now().millisecondsSinceEpoch}',
        name: rawName.isEmpty ? 'Artefak Koleksi' : rawName,
        category: selectedCategory,
        imagePath: _imagePath,
        accentColor: _notes.first.dominantColor,
        scale: _selectedScale,
        notes: List<ArtifactNote>.from(_notes),
        createdAt: DateTime.now(),
      );
      widget.archiveStore.addArtifact(item);
      _showSnack('"${item.name}" disimpan ke Arsip Komunitas.');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF222222),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header ringkas + status engine audio.
            Row(
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ArtifactTone',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Sonifikasi Visual Koleksi',
                      style: TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                GlassPanel(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  borderRadius: 20,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.audioEngine.isUsingFallback
                            ? Icons.graphic_eq_rounded
                            : Icons.music_note_rounded,
                        size: 14,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.audioEngine.isUsingFallback
                            ? 'Synth Mode'
                            : 'MIDI .sf2',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Area Preview + Garis Scanner.
            ScannerPreview(
              imagePath: _imagePath,
              notes: _notes,
              activeStep: _activeStep,
              isPlaying: _isPlaying,
              tempoMs: _selectedTempo.intervalMs,
              isAnalyzing: _isAnalyzing,
              onLoadDemoPattern: _loadDemoPattern,
            ),
            const SizedBox(height: 14),

            // Panel Kontrol Glassmorphism: Scale & Tempo.
            GlassPanel(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'SCALE',
                        style: TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Spacer(),
                      _SegmentedRow<PentatonicScale>(
                        items: PentatonicScale.values,
                        selected: _selectedScale,
                        labelBuilder: (s) => s.shortLabel,
                        onSelected: _changeScale,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'TEMPO',
                        style: TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Spacer(),
                      _SegmentedRow<PlaybackTempo>(
                        items: PlaybackTempo.values,
                        selected: _selectedTempo,
                        labelBuilder: (t) => '${t.label} (${t.intervalMs}ms)',
                        onSelected: _changeTempo,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Tombol Ambil Foto & Pilih Galeri.
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: Icons.camera_alt_outlined,
                    label: 'Ambil Foto',
                    onTap: () => _pickImage(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.photo_library_outlined,
                    label: 'Pilih Galeri',
                    onTap: () => _pickImage(ImageSource.gallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Tombol Play / Stop & Simpan ke Arsip.
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: _togglePlayStop,
                    icon: Icon(
                      _isPlaying
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(_isPlaying ? 'Stop' : 'Play'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: _notes.isEmpty ? null : _openSaveDialog,
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Simpan'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white24,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedRow<T> extends StatelessWidget {
  const _SegmentedRow({
    required this.items,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
  });

  final List<T> items;
  final T selected;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: items.map((item) {
        final isSelected = item == selected;
        return GestureDetector(
          onTap: () => onSelected(item),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.1),
              ),
            ),
            child: Text(
              labelBuilder(item),
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.white70,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF161616),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: Colors.white70),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
