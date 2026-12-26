import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_note.dart';
import '../services/history_lookup_service.dart';
import 'glass_panel.dart';

/// Editorial "History Through The Time" view:
/// Warm antique parchment palette, live vertical scanner, 24 real instruments,
/// and English Wikipedia historical lookup ("History not known" fallback).
class ArtifactEditorialBody extends StatefulWidget {
  const ArtifactEditorialBody({
    super.key,
    required this.imagePath,
    required this.notes,
    required this.editorial,
    required this.activeStep,
    required this.isPlaying,
    required this.selectedScale,
    required this.selectedTempo,
    required this.selectedInstrument,
    required this.historyRecord,
    required this.isLoadingHistory,
    required this.onTogglePlay,
    required this.onChangeScale,
    required this.onChangeTempo,
    required this.onChangeInstrument,
    required this.onSearchHistory,
    this.onSave,
    this.onPickCamera,
    this.onPickGallery,
    this.trailingBottomPadding = 110,
  });

  final String? imagePath;
  final List<ArtifactNote> notes;
  final ArtifactEditorialInfo editorial;
  final int activeStep;
  final bool isPlaying;
  final PentatonicScale selectedScale;
  final PlaybackTempo selectedTempo;
  final ArtifactInstrument selectedInstrument;
  final HistoricalRecord? historyRecord;
  final bool isLoadingHistory;
  final VoidCallback onTogglePlay;
  final ValueChanged<PentatonicScale> onChangeScale;
  final ValueChanged<PlaybackTempo> onChangeTempo;
  final ValueChanged<ArtifactInstrument> onChangeInstrument;
  final ValueChanged<String> onSearchHistory;
  final VoidCallback? onSave;
  final VoidCallback? onPickCamera;
  final VoidCallback? onPickGallery;
  final double trailingBottomPadding;

  @override
  State<ArtifactEditorialBody> createState() => _ArtifactEditorialBodyState();
}

class _ArtifactEditorialBodyState extends State<ArtifactEditorialBody> {
  final TextEditingController _historyQueryController = TextEditingController();

  static const Color _inkColor = Color(0xFF1E1813);
  static const Color _sepiaColor = Color(0xFF6D5236);

  static const List<String> _quickHistoricalQueries = [
    'Leonardo da Vinci',
    'Mona Lisa',
    'Great Wall of China',
    'Terracotta Army',
    'Ming dynasty',
    'Majapahit',
  ];

  @override
  void dispose() {
    _historyQueryController.dispose();
    super.dispose();
  }

  void _openInstrumentPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFF3E9D7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _sepiaColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Text(
                      'Select Real Instrument (24)',
                      style: TextStyle(
                        color: _inkColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: ArtifactInstrument.values.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: _sepiaColor.withValues(alpha: 0.12),
                  ),
                  itemBuilder: (_, index) {
                    final inst = ArtifactInstrument.values[index];
                    final selected = inst == widget.selectedInstrument;
                    return ListTile(
                      dense: true,
                      selected: selected,
                      selectedTileColor: _sepiaColor.withValues(alpha: 0.12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      leading: Icon(
                        inst.isPercussion
                            ? Icons.album_outlined
                            : Icons.music_note_rounded,
                        color: selected ? _inkColor : _sepiaColor,
                      ),
                      title: Text(
                        inst.label,
                        style: TextStyle(
                          color: _inkColor,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        inst.region,
                        style: TextStyle(
                          color: _sepiaColor.withValues(alpha: 0.85),
                          fontSize: 11,
                        ),
                      ),
                      trailing: selected
                          ? const Icon(Icons.check_circle, color: _inkColor)
                          : null,
                      onTap: () {
                        widget.onChangeInstrument(inst);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final notes = widget.notes;
    final currentNote = notes.isNotEmpty &&
            widget.activeStep >= 0 &&
            widget.activeStep < notes.length
        ? notes[widget.activeStep]
        : null;
    final history = widget.historyRecord ?? HistoricalRecord.notKnown();

    return Container(
      color: widget.editorial.backdropColor,
      child: Stack(
        children: [
          Positioned(
            top: 320,
            left: -80,
            child: _AtmosphericGlow(
              color: widget.editorial.glowColor.withValues(alpha: 0.16),
              size: 280,
            ),
          ),
          Positioned(
            top: 680,
            right: -70,
            child: _AtmosphericGlow(
              color: widget.editorial.glowColor.withValues(alpha: 0.14),
              size: 300,
            ),
          ),
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: widget.trailingBottomPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. HERO + MISTY PARCHMENT FADE + LIVE SCANNER
                SizedBox(
                  height: 360,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final stepCount = notes.isEmpty ? 16 : notes.length;
                      final stepWidth = width / stepCount;
                      final scannerX = widget.activeStep >= 0
                          ? (widget.activeStep * stepWidth) + (stepWidth / 2)
                          : 0.0;

                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (widget.imagePath != null)
                            Image.file(
                              File(widget.imagePath!),
                              fit: BoxFit.cover,
                            )
                          else
                            _SpectrumHeroArt(notes: notes),

                          // Misty parchment cloud fade into backdrop.
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0.0, 0.35, 0.72, 1.0],
                                colors: [
                                  Colors.black.withValues(alpha: 0.32),
                                  Colors.transparent,
                                  widget.editorial.backdropColor
                                      .withValues(alpha: 0.72),
                                  widget.editorial.backdropColor,
                                ],
                              ),
                            ),
                          ),

                          // Glowing vertical scanner line.
                          if (notes.isNotEmpty && widget.activeStep >= 0)
                            AnimatedPositioned(
                              duration: Duration(
                                milliseconds: widget.isPlaying
                                    ? (widget.selectedTempo.intervalMs * 0.85)
                                        .round()
                                    : 220,
                              ),
                              curve: Curves.easeOutCubic,
                              left: (scannerX - 1.5).clamp(0.0, width - 3.0),
                              top: 0,
                              bottom: 24,
                              child: Container(
                                width: 3,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                      blurRadius: 14,
                                      spreadRadius: 2,
                                    ),
                                    BoxShadow(
                                      color: (currentNote?.dominantColor ??
                                              widget.editorial.glowColor)
                                          .withValues(alpha: 0.55),
                                      blurRadius: 24,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Editorial headline inspired by "NEFELA — HISTORY THROUGH THE TIME".
                          Positioned(
                            left: 22,
                            right: 22,
                            bottom: 18,
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7EFE2)
                                        .withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _sepiaColor.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: currentNote?.dominantColor ??
                                              _sepiaColor,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        widget.isPlaying && currentNote != null
                                            ? '${widget.selectedInstrument.label.toUpperCase()} · ${currentNote.displayLabel}'
                                            : '${widget.selectedInstrument.label.toUpperCase()} · ${widget.selectedScale.shortLabel.toUpperCase()}',
                                        style: const TextStyle(
                                          color: _inkColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.9,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  widget.editorial.headline,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: _inkColor,
                                    fontSize: 36,
                                    height: 0.96,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'HISTORY THROUGH THE TIME',
                                  style: TextStyle(
                                    color: _sepiaColor.withValues(alpha: 0.95),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // 2. LEAD STATEMENT & PILL BUTTONS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Text(
                        widget.editorial.leadStatement,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _inkColor.withValues(alpha: 0.88),
                          fontSize: 15.5,
                          height: 1.45,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: widget.onTogglePlay,
                            icon: Icon(
                              widget.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              widget.isPlaying
                                  ? 'PAUSE MUSIC'
                                  : 'PLAY SOUNDTRACK',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _inkColor,
                              foregroundColor: const Color(0xFFF6EDE0),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openInstrumentPicker(context),
                            icon: const Icon(Icons.piano_outlined, size: 16),
                            label: Text(
                              widget.selectedInstrument.label,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _inkColor,
                              side: BorderSide(
                                color: _sepiaColor.withValues(alpha: 0.45),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                          if (widget.onSave != null)
                            OutlinedButton.icon(
                              onPressed: widget.onSave,
                              icon: const Icon(
                                Icons.bookmark_add_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'SAVE ARCHIVE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _inkColor,
                                side: BorderSide(
                                  color: _sepiaColor.withValues(alpha: 0.4),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                shape: const StadiumBorder(),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // 3. 16-COLUMN COLOR SPECTRUM BAR
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 20,
                        child: Row(
                          children: List.generate(notes.length, (i) {
                            final isCurrent = i == widget.activeStep;
                            return Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 1.5),
                                decoration: BoxDecoration(
                                  color: notes[i].dominantColor,
                                  borderRadius: BorderRadius.circular(4),
                                  border: isCurrent
                                      ? Border.all(
                                          color: _inkColor,
                                          width: 1.8,
                                        )
                                      : null,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '16-COLUMN CHROMATIC SCORE',
                        style: TextStyle(
                          color: _sepiaColor.withValues(alpha: 0.8),
                          fontSize: 10,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 4. HISTORICAL RECORD LOOKUP (ENGLISH WIKIPEDIA + "HISTORY NOT KNOWN")
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassPanel(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.menu_book_rounded,
                              size: 18,
                              color: _sepiaColor,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'HISTORICAL ARCHIVE (ENGLISH)',
                              style: TextStyle(
                                color: _inkColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _historyQueryController,
                                style: const TextStyle(
                                  color: _inkColor,
                                  fontSize: 13,
                                ),
                                textInputAction: TextInputAction.search,
                                onSubmitted: widget.onSearchHistory,
                                decoration: InputDecoration(
                                  hintText:
                                      'Identify subject (e.g. Leonardo da Vinci, Mona Lisa)...',
                                  hintStyle: TextStyle(
                                    color: _sepiaColor.withValues(alpha: 0.65),
                                    fontSize: 12,
                                  ),
                                  isDense: true,
                                  filled: true,
                                  fillColor: const Color(0xFFFDF8F0),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: _sepiaColor.withValues(alpha: 0.3),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: () => widget.onSearchHistory(
                                _historyQueryController.text,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: _inkColor,
                                foregroundColor: const Color(0xFFF7EFE2),
                              ),
                              icon: const Icon(Icons.search_rounded, size: 20),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _quickHistoricalQueries.map((q) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ActionChip(
                                  label: Text(q),
                                  labelStyle: const TextStyle(
                                    color: _inkColor,
                                    fontSize: 11,
                                  ),
                                  backgroundColor: const Color(0xFFEADBC3),
                                  side: BorderSide(
                                    color: _sepiaColor.withValues(alpha: 0.25),
                                  ),
                                  onPressed: () {
                                    _historyQueryController.text = q;
                                    widget.onSearchHistory(q);
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (widget.isLoadingHistory)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: _inkColor,
                                strokeWidth: 2,
                              ),
                            ),
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (history.thumbnailUrl != null) ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        history.thumbnailUrl!,
                                        width: 78,
                                        height: 94,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            const SizedBox.shrink(),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            history.title,
                                            style: const TextStyle(
                                              color: _inkColor,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            history.subtitle,
                                            style: TextStyle(
                                              color: _sepiaColor.withValues(
                                                alpha: 0.9,
                                              ),
                                              fontSize: 12,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                              ] else ...[
                                Text(
                                  history.title,
                                  style: const TextStyle(
                                    color: _inkColor,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  history.subtitle,
                                  style: TextStyle(
                                    color: _sepiaColor.withValues(alpha: 0.9),
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Text(
                                history.summary,
                                style: TextStyle(
                                  color: _inkColor.withValues(alpha: 0.86),
                                  fontSize: 13.5,
                                  height: 1.58,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 26),

                // 5. Q & A SONIC BREAKDOWN
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: Text(
                          'SONIC & VISUAL NOTES',
                          style: TextStyle(
                            color: _inkColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      ...widget.editorial.sections.map((section) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section.question,
                                style: const TextStyle(
                                  color: _inkColor,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                section.answer,
                                style: TextStyle(
                                  color: _inkColor.withValues(alpha: 0.82),
                                  fontSize: 13.5,
                                  height: 1.55,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // 6. PULL QUOTE
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                  child: Text(
                    widget.editorial.pullQuote,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _inkColor,
                      fontSize: 18,
                      height: 1.38,
                      fontWeight: FontWeight.w600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // 7. SCALE, TEMPO & CAMERA CONTROLS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassPanel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Text(
                              'SCALE',
                              style: TextStyle(
                                color: _sepiaColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const Spacer(),
                            _ChoiceStrip<PentatonicScale>(
                              items: PentatonicScale.values,
                              selected: widget.selectedScale,
                              labelBuilder: (s) => s.shortLabel,
                              onSelected: widget.onChangeScale,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          color: _sepiaColor.withValues(alpha: 0.16),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Text(
                              'TEMPO',
                              style: TextStyle(
                                color: _sepiaColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const Spacer(),
                            _ChoiceStrip<PlaybackTempo>(
                              items: PlaybackTempo.values,
                              selected: widget.selectedTempo,
                              labelBuilder: (t) =>
                                  '${t.label} (${t.intervalMs}ms)',
                              onSelected: widget.onChangeTempo,
                            ),
                          ],
                        ),
                        if (widget.onPickCamera != null &&
                            widget.onPickGallery != null) ...[
                          const SizedBox(height: 12),
                          Divider(
                            height: 1,
                            color: _sepiaColor.withValues(alpha: 0.16),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: widget.onPickCamera,
                                  icon: const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Take Photo'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _inkColor,
                                    side: BorderSide(
                                      color: _sepiaColor.withValues(alpha: 0.35),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: widget.onPickGallery,
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Gallery'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _inkColor,
                                    side: BorderSide(
                                      color: _sepiaColor.withValues(alpha: 0.35),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpectrumHeroArt extends StatelessWidget {
  const _SpectrumHeroArt({required this.notes});

  final List<ArtifactNote> notes;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: notes.map((note) {
        return Expanded(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  note.dominantColor.withValues(alpha: 0.92),
                  note.dominantColor.withValues(alpha: 0.45),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AtmosphericGlow extends StatelessWidget {
  const _AtmosphericGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, Colors.transparent],
          ),
        ),
      ),
    );
  }
}

class _ChoiceStrip<T> extends StatelessWidget {
  const _ChoiceStrip({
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
        final active = item == selected;
        return GestureDetector(
          onTap: () => onSelected(item),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xFF1E1813)
                  : const Color(0xFFEADBC3).withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active
                    ? const Color(0xFF1E1813)
                    : const Color(0xFF6D5236).withValues(alpha: 0.28),
              ),
            ),
            child: Text(
              labelBuilder(item),
              style: TextStyle(
                color: active
                    ? const Color(0xFFF6EDE0)
                    : const Color(0xFF1E1813),
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
