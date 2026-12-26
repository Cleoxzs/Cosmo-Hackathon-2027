import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_note.dart';
import '../services/audio_engine_service.dart';
import '../services/history_lookup_service.dart';
import 'glass_panel.dart';

/// Editorial "History Through The Time" view:
/// Fixed slow old-tone + reverb soundtrack, automatic English historical record,
/// and 24 real SoundFont instruments.
class ArtifactEditorialBody extends StatelessWidget {
  const ArtifactEditorialBody({
    super.key,
    required this.imagePath,
    required this.notes,
    required this.editorial,
    required this.activeStep,
    required this.isPlaying,
    required this.selectedScale,
    required this.selectedInstrument,
    required this.historyRecord,
    required this.isLoadingHistory,
    required this.onTogglePlay,
    required this.onChangeScale,
    required this.onChangeInstrument,
    this.onSave,
    this.onPickCamera,
    this.onPickGallery,
    this.onBackHome,
    this.trailingBottomPadding = 110,
  });

  final String? imagePath;
  final List<ArtifactNote> notes;
  final ArtifactEditorialInfo editorial;
  final int activeStep;
  final bool isPlaying;
  final PentatonicScale selectedScale;
  final ArtifactInstrument selectedInstrument;
  final HistoricalRecord? historyRecord;
  final bool isLoadingHistory;
  final VoidCallback onTogglePlay;
  final ValueChanged<PentatonicScale> onChangeScale;
  final ValueChanged<ArtifactInstrument> onChangeInstrument;
  final VoidCallback? onSave;
  final VoidCallback? onPickCamera;
  final VoidCallback? onPickGallery;
  final VoidCallback? onBackHome;
  final double trailingBottomPadding;

  static const Color _inkColor = Color(0xFF1E1813);
  static const Color _sepiaColor = Color(0xFF6D5236);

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
                    final selected = inst == selectedInstrument;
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
                        onChangeInstrument(inst);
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
    final currentNote =
        notes.isNotEmpty && activeStep >= 0 && activeStep < notes.length
            ? notes[activeStep]
            : null;
    final history = historyRecord ?? HistoricalRecord.notKnown();

    return Container(
      color: editorial.backdropColor,
      child: Stack(
        children: [
          Positioned(
            top: 320,
            left: -80,
            child: _AtmosphericGlow(
              color: editorial.glowColor.withValues(alpha: 0.16),
              size: 280,
            ),
          ),
          Positioned(
            top: 680,
            right: -70,
            child: _AtmosphericGlow(
              color: editorial.glowColor.withValues(alpha: 0.14),
              size: 300,
            ),
          ),
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: trailingBottomPadding),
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
                      final scannerX = activeStep >= 0
                          ? (activeStep * stepWidth) + (stepWidth / 2)
                          : 0.0;

                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (imagePath != null)
                            Image.file(
                              File(imagePath!),
                              fit: BoxFit.cover,
                            )
                          else
                            _SpectrumHeroArt(notes: notes),

                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0.0, 0.35, 0.72, 1.0],
                                colors: [
                                  Colors.black.withValues(alpha: 0.32),
                                  Colors.transparent,
                                  editorial.backdropColor
                                      .withValues(alpha: 0.72),
                                  editorial.backdropColor,
                                ],
                              ),
                            ),
                          ),

                          if (notes.isNotEmpty && activeStep >= 0)
                            AnimatedPositioned(
                              duration: Duration(
                                milliseconds: isPlaying
                                    ? (AudioEngineService.fixedSlowStepMs * 0.85)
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
                                              editorial.glowColor)
                                          .withValues(alpha: 0.55),
                                      blurRadius: 24,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          if (onBackHome != null)
                            Positioned(
                              top: MediaQuery.of(context).padding.top + 10,
                              left: 14,
                              child: IconButton(
                                onPressed: onBackHome,
                                tooltip: 'Back to Home',
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFFF7EFE2)
                                      .withValues(alpha: 0.85),
                                  foregroundColor: _inkColor,
                                ),
                                icon: const Icon(Icons.home_outlined),
                              ),
                            ),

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
                                        .withValues(alpha: 0.88),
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
                                        isPlaying && currentNote != null
                                            ? '${selectedInstrument.label.toUpperCase()} · OLD-TONE REVERB'
                                            : '${selectedInstrument.label.toUpperCase()} · ${selectedScale.shortLabel.toUpperCase()}',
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
                                  history.found
                                      ? history.title.toUpperCase()
                                      : editorial.headline,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _inkColor,
                                    fontSize: 32,
                                    height: 1.0,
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

                // 2. LEAD STATEMENT & PILL CONTROLS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Text(
                        editorial.leadStatement,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _inkColor.withValues(alpha: 0.88),
                          fontSize: 15,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: onTogglePlay,
                            icon: Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isPlaying ? 'PAUSE MUSIC' : 'PLAY SOUNDTRACK',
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
                              selectedInstrument.label,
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
                          if (onSave != null)
                            OutlinedButton.icon(
                              onPressed: onSave,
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

                // 3. 16-COLUMN CHROMATIC SCORE
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 20,
                        child: Row(
                          children: List.generate(notes.length, (i) {
                            final isCurrent = i == activeStep;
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
                        '16-COLUMN CHROMATIC SCORE · SLOW REVERB',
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

                // 4. AUTOMATIC HISTORICAL RECORD (ENGLISH — NO TYPING REQUIRED)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassPanel(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 18,
                              color: _sepiaColor,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'HISTORICAL BACKGROUND',
                              style: TextStyle(
                                color: _inkColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (isLoadingHistory)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 18),
                            child: Center(
                              child: Column(
                                children: [
                                  CircularProgressIndicator(
                                    color: _inkColor,
                                    strokeWidth: 2,
                                  ),
                                  SizedBox(height: 10),
                                  Text(
                                    'Identifying object & loading English history...',
                                    style: TextStyle(
                                      color: _sepiaColor,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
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
                                        width: 82,
                                        height: 98,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            const SizedBox.shrink(),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            history.title,
                                            style: const TextStyle(
                                              color: _inkColor,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            history.subtitle,
                                            style: TextStyle(
                                              color: _sepiaColor.withValues(
                                                alpha: 0.95,
                                              ),
                                              fontSize: 12.5,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                              ] else ...[
                                Text(
                                  history.title,
                                  style: const TextStyle(
                                    color: _inkColor,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  history.subtitle,
                                  style: TextStyle(
                                    color: _sepiaColor.withValues(alpha: 0.95),
                                    fontSize: 12.5,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Text(
                                history.summary,
                                style: TextStyle(
                                  color: _inkColor.withValues(alpha: 0.88),
                                  fontSize: 14,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 26),

                // 5. SONIC & VISUAL NOTES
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
                      ...editorial.sections.map((section) {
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
                    editorial.pullQuote,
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

                // 7. SCALE & NEW PHOTO CONTROLS (NO SPEED/TEMPO CONTROL)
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
                              selected: selectedScale,
                              labelBuilder: (s) => s.shortLabel,
                              onSelected: onChangeScale,
                            ),
                          ],
                        ),
                        if (onPickCamera != null && onPickGallery != null) ...[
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
                                  onPressed: onPickCamera,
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
                                  onPressed: onPickGallery,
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
