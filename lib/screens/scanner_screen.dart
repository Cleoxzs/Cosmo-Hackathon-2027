import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_item.dart';
import '../models/artifact_note.dart';
import '../services/archive_store.dart';
import '../services/audio_engine_service.dart';
import '../services/sonification_service.dart';
import '../widgets/artifact_editorial_body.dart';
import '../widgets/glass_panel.dart';

/// Halaman utama mobile (Android & iOS): memotret/memilih artefak, langsung memutar
/// musik pentatonik, dan menampilkan informasi editorial untuk dibaca sambil mendengarkan.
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
  ArtifactEditorialInfo? _editorial;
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
        _editorial = result.editorial;
        _activeStep = 0;
        _isAnalyzing = false;
      });

      // Otomatis putar musik agar user langsung mendengarkan sambil membaca cerita.
      await _startPlayback();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showSnack('Gagal memproses gambar: $e');
    }
  }

  Future<void> _loadDemoPattern() async {
    await _stopPlayback();
    const baseColor = Color(0xFF9C5B34);
    final demoNotes = SonificationService.generateDummyNotes(
      scale: _selectedScale,
      baseColor: baseColor,
      seed: DateTime.now().millisecond,
    );
    final demoEditorial = SonificationService.buildEditorialFromNotes(
      notes: demoNotes,
      scale: _selectedScale,
      avgR: 165,
      avgG: 95,
      avgB: 55,
      avgBrightness: 132,
      customHeadline: 'TERRACOTTA\nECHOES',
    );
    setState(() {
      _imagePath = null;
      _notes = demoNotes;
      _editorial = demoEditorial;
      _activeStep = 0;
    });
    await _startPlayback();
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
    if (_notes.isEmpty || _editorial == null) {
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
        editorial: _editorial!,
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
    if (_isAnalyzing) {
      return const ColoredBox(
        color: Color(0xFF0D0D0D),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              SizedBox(height: 14),
              Text(
                'Menyusun melodi & cerita artefak...',
                style: TextStyle(color: Color(0xFFD0D0D0), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    // Jika belum ada foto/contoh yang dipindai, tampilkan layar awal mobile-first.
    if (_notes.isEmpty || _editorial == null) {
      return _InitialCaptureView(
        audioEngineStatus: widget.audioEngine.isUsingFallback
            ? 'Synth Mode'
            : 'MIDI .sf2',
        onCamera: () => _pickImage(ImageSource.camera),
        onGallery: () => _pickImage(ImageSource.gallery),
        onDemo: _loadDemoPattern,
      );
    }

    final currentNote =
        _activeStep >= 0 && _activeStep < _notes.length
            ? _notes[_activeStep]
            : null;

    // Setelah foto dipindai, tampilkan halaman editorial penuh + musik live.
    return Stack(
      children: [
        ArtifactEditorialBody(
          imagePath: _imagePath,
          notes: _notes,
          editorial: _editorial!,
          activeStep: _activeStep,
          isPlaying: _isPlaying,
          selectedScale: _selectedScale,
          selectedTempo: _selectedTempo,
          onTogglePlay: _togglePlayStop,
          onChangeScale: _changeScale,
          onChangeTempo: _changeTempo,
          onSave: _openSaveDialog,
          onPickCamera: () => _pickImage(ImageSource.camera),
          onPickGallery: () => _pickImage(ImageSource.gallery),
        ),

        // Mini-player glassmorphism melayang di bawah agar kontrol tetap mudah dijangkau saat membaca.
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          child: SafeArea(
            top: false,
            child: GlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              borderRadius: 16,
              opacity: 0.18,
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: currentNote?.dominantColor ?? Colors.white54,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _activeStep >= 0
                          ? 'Step ${(_activeStep + 1).toString().padLeft(2, '0')}/${_notes.length} · ${currentNote?.displayLabel ?? '—'}'
                          : 'Siap diputar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _pickImage(ImageSource.camera),
                    tooltip: 'Foto Baru',
                    icon: const Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    onPressed: _togglePlayStop,
                    tooltip: _isPlaying ? 'Stop' : 'Play',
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
    );
  }
}

class _InitialCaptureView extends StatelessWidget {
  const _InitialCaptureView({
    required this.audioEngineStatus,
    required this.onCamera,
    required this.onGallery,
    required this.onDemo,
  });

  final String audioEngineStatus;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'ArtifactTone',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                GlassPanel(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  borderRadius: 20,
                  child: Text(
                    audioEngineStatus,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: const Color(0xFF161616),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 44,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Potret Artefak.\nDengarkan Ceritanya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Unggah atau foto benda koleksi Anda untuk menciptakan musik ambient pentatonik sekaligus membaca profil visualnya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.58),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onCamera,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Ambil Foto Artefak'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onGallery,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Pilih dari Galeri'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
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
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: onDemo,
                    child: Text(
                      'Coba Contoh Editorial (Demo)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
