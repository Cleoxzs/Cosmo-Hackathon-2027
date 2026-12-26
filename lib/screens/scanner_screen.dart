import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_item.dart';
import '../models/artifact_note.dart';
import '../services/archive_store.dart';
import '../services/audio_engine_service.dart';
import '../services/history_lookup_service.dart';
import '../services/sonification_service.dart';
import '../widgets/artifact_editorial_body.dart';
import '../widgets/glass_panel.dart';

/// Main mobile screen (Android & iOS): capture/upload an artifact, listen to
/// real SoundFont instruments, and read English historical context.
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
  final HistoryLookupService _historyService = HistoryLookupService();

  static const Color _inkColor = Color(0xFF1E1813);
  static const Color _sepiaColor = Color(0xFF6D5236);

  String? _imagePath;
  List<ArtifactNote> _notes = [];
  ArtifactEditorialInfo? _editorial;
  PentatonicScale _selectedScale = PentatonicScale.cMajor;
  PlaybackTempo _selectedTempo = PlaybackTempo.medium;
  ArtifactInstrument _selectedInstrument = ArtifactInstrument.feltPiano;

  HistoricalRecord? _historyRecord;
  bool _isLoadingHistory = false;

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
        _historyRecord = HistoricalRecord.notKnown();
      });

      final bytes = await File(picked.path).readAsBytes();
      final result = await _sonification.analyzeImageBytes(bytes);

      if (!mounted) return;
      setState(() {
        _notes = result.notes;
        _selectedScale = result.detectedScale;
        _selectedInstrument = result.suggestedInstrument;
        _editorial = result.editorial;
        _activeStep = 0;
        _isAnalyzing = false;
      });

      await _startPlayback();
      await _autoIdentifyOrPrompt(picked.path);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showSnack('Failed to process image: $e');
    }
  }

  Future<void> _loadDemoPattern() async {
    await _stopPlayback();
    const baseColor = Color(0xFFB58C5A);
    final demoNotes = SonificationService.generateDummyNotes(
      scale: _selectedScale,
      baseColor: baseColor,
      seed: DateTime.now().millisecond,
    );
    final demoEditorial = SonificationService.buildEditorialFromNotes(
      notes: demoNotes,
      scale: _selectedScale,
      avgR: 185,
      avgG: 145,
      avgB: 95,
      avgBrightness: 142,
      customHeadline: 'NEFELA\nCHRONICLE',
    );
    setState(() {
      _imagePath = null;
      _notes = demoNotes;
      _selectedInstrument = ArtifactInstrument.guzheng;
      _editorial = demoEditorial;
      _activeStep = 0;
      _isLoadingHistory = true;
    });

    await _startPlayback();
    await _searchHistory('Leonardo da Vinci');
  }

  Future<void> _searchHistory(String query) async {
    setState(() => _isLoadingHistory = true);
    final record = await _historyService.lookupHistory(query);
    if (!mounted) return;
    setState(() {
      _historyRecord = record;
      _isLoadingHistory = false;
      if (record.found) {
        _selectedInstrument = _matchEraInstrument(
          '${record.title} ${record.subtitle}',
          _selectedInstrument,
        );
      }
    });
  }

  ArtifactInstrument _matchEraInstrument(
    String contextText,
    ArtifactInstrument fallback,
  ) {
    final lower = contextText.toLowerCase();
    if (lower.contains('mona lisa') ||
        lower.contains('leonardo') ||
        lower.contains('renaissance') ||
        lower.contains('florence')) {
      return ArtifactInstrument.lute;
    }
    if (lower.contains('china') ||
        lower.contains('ming') ||
        lower.contains('terracotta') ||
        lower.contains('tang') ||
        lower.contains('qin')) {
      return ArtifactInstrument.guzheng;
    }
    if (lower.contains('japan') ||
        lower.contains('edo') ||
        lower.contains('samurai')) {
      return ArtifactInstrument.koto;
    }
    if (lower.contains('majapahit') ||
        lower.contains('java') ||
        lower.contains('indonesia') ||
        lower.contains('borobudur')) {
      return ArtifactInstrument.gamelan;
    }
    if (lower.contains('rome') ||
        lower.contains('roman') ||
        lower.contains('greece') ||
        lower.contains('greek') ||
        lower.contains('colosseum')) {
      return ArtifactInstrument.lyre;
    }
    if (lower.contains('persia') ||
        lower.contains('ottoman') ||
        lower.contains('egypt') ||
        lower.contains('taj mahal')) {
      return ArtifactInstrument.ney;
    }
    return fallback;
  }

  Future<void> _autoIdentifyOrPrompt(String filePath) async {
    final fileName = filePath.split(RegExp(r'[/\\]')).last;
    final stem = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
    final cleaned = stem
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\b\d+\b'), '')
        .trim();

    final isGenericName = cleaned.isEmpty ||
        RegExp(
          r'^(image|img|dsc|pxl|photo|pic|cap|scaled|screenshot|camera|whatsapp)',
          caseSensitive: false,
        ).hasMatch(cleaned);

    if (!isGenericName && cleaned.length >= 3) {
      await _searchHistory(cleaned);
      return;
    }

    if (!mounted) return;
    final controller = TextEditingController();
    const quickSubjects = [
      'Mona Lisa',
      'Leonardo da Vinci',
      'The Starry Night',
      'The Last Supper',
      'Great Wall of China',
      'Terracotta Army',
      'Colosseum',
      'Taj Mahal',
      'Majapahit',
    ];

    final chosenQuery = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF3E9D7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Identify This Artifact or Artwork',
                style: TextStyle(
                  color: _inkColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter who painted it or what is shown so we can load its English historical background while the music plays.',
                style: TextStyle(
                  color: _sepiaColor.withValues(alpha: 0.9),
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: false,
                style: const TextStyle(color: _inkColor, fontSize: 14),
                textInputAction: TextInputAction.search,
                onSubmitted: (val) => Navigator.pop(ctx, val),
                decoration: InputDecoration(
                  hintText: 'e.g. Mona Lisa, Leonardo da Vinci...',
                  hintStyle: TextStyle(
                    color: _sepiaColor.withValues(alpha: 0.6),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFDF8F0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _sepiaColor.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: quickSubjects.map((s) {
                  return ActionChip(
                    label: Text(s),
                    labelStyle: const TextStyle(color: _inkColor, fontSize: 11),
                    backgroundColor: const Color(0xFFEADBC3),
                    side: BorderSide(
                      color: _sepiaColor.withValues(alpha: 0.25),
                    ),
                    onPressed: () => Navigator.pop(ctx, s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, ''),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _sepiaColor,
                        side: BorderSide(
                          color: _sepiaColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text('Skip (Unknown)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, controller.text),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _inkColor,
                        foregroundColor: const Color(0xFFF6EDE0),
                      ),
                      child: const Text('Load History'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (chosenQuery != null && chosenQuery.trim().isNotEmpty) {
      await _searchHistory(chosenQuery);
    }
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

  Future<void> _changeInstrument(ArtifactInstrument instrument) async {
    if (_selectedInstrument == instrument) return;
    setState(() => _selectedInstrument = instrument);
    await widget.audioEngine.selectInstrument(instrument, channel: 0);
  }

  Future<void> _togglePlayStop() async {
    if (_notes.isEmpty) {
      _showSnack('Take a photo or load a sample first.');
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
    await widget.audioEngine.playArtifactNote(
      _notes[_activeStep],
      instrument: _selectedInstrument,
      channel: 0,
      stepIndex: _activeStep,
    );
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
      _showSnack('No scanned artifact available to save.');
      return;
    }

    final initialName = _historyRecord != null && _historyRecord!.found
        ? _historyRecord!.title
        : '';
    final nameController = TextEditingController(text: initialName);
    String selectedCategory = artifactCategories.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFFF3E9D7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: _sepiaColor.withValues(alpha: 0.3)),
              ),
              title: const Text(
                'Save to Archive',
                style: TextStyle(color: _inkColor, fontSize: 17),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    style: const TextStyle(color: _inkColor),
                    decoration: InputDecoration(
                      hintText: 'Artifact name (e.g. Mona Lisa)',
                      hintStyle: TextStyle(
                        color: _sepiaColor.withValues(alpha: 0.6),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFFDF8F0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _sepiaColor.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Category',
                    style: TextStyle(
                      color: _sepiaColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
                        selectedColor: _inkColor,
                        backgroundColor: const Color(0xFFEADBC3),
                        labelStyle: TextStyle(
                          color: active
                              ? const Color(0xFFF6EDE0)
                              : _inkColor,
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
                    'Cancel',
                    style: TextStyle(color: _sepiaColor),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _inkColor,
                    foregroundColor: const Color(0xFFF6EDE0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Save'),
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
        name: rawName.isEmpty ? 'Collected Artifact' : rawName,
        category: selectedCategory,
        imagePath: _imagePath,
        accentColor: _notes.first.dominantColor,
        scale: _selectedScale,
        instrument: _selectedInstrument,
        notes: List<ArtifactNote>.from(_notes),
        editorial: _editorial!,
        history: _historyRecord,
        createdAt: DateTime.now(),
      );
      widget.archiveStore.addArtifact(item);
      _showSnack('"${item.name}" saved to Community Archive.');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _inkColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isAnalyzing) {
      return const ColoredBox(
        color: Color(0xFFF3E9D7),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: _inkColor, strokeWidth: 2),
              SizedBox(height: 14),
              Text(
                'Composing soundtrack & reading artifact...',
                style: TextStyle(color: _inkColor, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    if (_notes.isEmpty || _editorial == null) {
      return _InitialCaptureView(
        audioEngineStatus: widget.audioEngine.engineStatusLabel,
        onCamera: () => _pickImage(ImageSource.camera),
        onGallery: () => _pickImage(ImageSource.gallery),
        onDemo: _loadDemoPattern,
      );
    }

    final currentNote =
        _activeStep >= 0 && _activeStep < _notes.length
            ? _notes[_activeStep]
            : null;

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
          selectedInstrument: _selectedInstrument,
          historyRecord: _historyRecord,
          isLoadingHistory: _isLoadingHistory,
          onTogglePlay: _togglePlayStop,
          onChangeScale: _changeScale,
          onChangeTempo: _changeTempo,
          onChangeInstrument: _changeInstrument,
          onSearchHistory: _searchHistory,
          onSave: _openSaveDialog,
          onPickCamera: () => _pickImage(ImageSource.camera),
          onPickGallery: () => _pickImage(ImageSource.gallery),
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          child: SafeArea(
            top: false,
            child: GlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              borderRadius: 16,
              opacity: 0.88,
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: currentNote?.dominantColor ?? _sepiaColor,
                      border: Border.all(
                        color: _inkColor.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _activeStep >= 0
                          ? '${_selectedInstrument.label} · ${currentNote?.displayLabel ?? '—'}'
                          : 'Ready to play',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _inkColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _pickImage(ImageSource.camera),
                    tooltip: 'New Photo',
                    icon: const Icon(
                      Icons.camera_alt_outlined,
                      color: _sepiaColor,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    onPressed: _togglePlayStop,
                    tooltip: _isPlaying ? 'Pause' : 'Play',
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
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ArtifactTone',
                      style: TextStyle(
                        color: Color(0xFF1E1813),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'HISTORY THROUGH THE TIME',
                      style: TextStyle(
                        color: Color(0xFF6D5236),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                GlassPanel(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  borderRadius: 20,
                  child: Text(
                    audioEngineStatus,
                    style: const TextStyle(
                      color: Color(0xFF1E1813),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: const Color(0xFFEADBC3),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF6D5236).withValues(alpha: 0.28),
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.account_balance_outlined,
                    size: 44,
                    color: Color(0xFF6D5236),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Capture History.\nHear Its Era.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF1E1813),
                      fontSize: 26,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Photograph an artifact, painting, or monument to hear real historical instruments while exploring its English chronicle.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF1E1813).withValues(alpha: 0.72),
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
                      label: const Text('Take Photo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E1813),
                        foregroundColor: const Color(0xFFF6EDE0),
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
                      label: const Text('Choose from Gallery'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E1813),
                        side: BorderSide(
                          color:
                              const Color(0xFF6D5236).withValues(alpha: 0.45),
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
                    child: const Text(
                      'Try Editorial Sample (Demo)',
                      style: TextStyle(
                        color: Color(0xFF6D5236),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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
