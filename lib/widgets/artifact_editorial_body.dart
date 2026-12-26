import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_note.dart';
import 'glass_panel.dart';

/// Tampilan editorial imersif (gaya majalah/museum) yang memadukan foto artefak,
/// garis scanner live, dan informasi cerita yang bisa dibaca sambil musik diputar.
class ArtifactEditorialBody extends StatelessWidget {
  const ArtifactEditorialBody({
    super.key,
    required this.imagePath,
    required this.notes,
    required this.editorial,
    required this.activeStep,
    required this.isPlaying,
    required this.selectedScale,
    required this.selectedTempo,
    required this.onTogglePlay,
    required this.onChangeScale,
    required this.onChangeTempo,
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
  final VoidCallback onTogglePlay;
  final ValueChanged<PentatonicScale> onChangeScale;
  final ValueChanged<PlaybackTempo> onChangeTempo;
  final VoidCallback? onSave;
  final VoidCallback? onPickCamera;
  final VoidCallback? onPickGallery;
  final double trailingBottomPadding;

  @override
  Widget build(BuildContext context) {
    final currentNote =
        notes.isNotEmpty && activeStep >= 0 && activeStep < notes.length
            ? notes[activeStep]
            : null;

    return Container(
      color: editorial.backdropColor,
      child: Stack(
        children: [
          // Lapisan glow atmosferik lembut di latar belakang (menyerupai awan/kabut pada referensi).
          Positioned(
            top: 320,
            left: -80,
            child: _AtmosphericGlow(
              color: editorial.glowColor.withValues(alpha: 0.18),
              size: 280,
            ),
          ),
          Positioned(
            top: 660,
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
                // 1. HERO FULL-BLEED + GARIS SCANNER VERTIKAL + FADE KE BACKDROP
                SizedBox(
                  height: 370,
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

                          // Gradasi lembut atas & bawah agar foto melebur ke latar editorial.
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0.0, 0.35, 0.72, 1.0],
                                colors: [
                                  Colors.black.withValues(alpha: 0.45),
                                  Colors.transparent,
                                  editorial.backdropColor
                                      .withValues(alpha: 0.65),
                                  editorial.backdropColor,
                                ],
                              ),
                            ),
                          ),

                          // Garis scanner vertikal bercahaya putih.
                          if (notes.isNotEmpty && activeStep >= 0)
                            AnimatedPositioned(
                              duration: Duration(
                                milliseconds: isPlaying
                                    ? (selectedTempo.intervalMs * 0.85).round()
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
                                          Colors.white.withValues(alpha: 0.75),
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

                          // Judul editorial besar di atas hero.
                          Positioned(
                            left: 24,
                            right: 24,
                            bottom: 26,
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.42),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.22),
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
                                              Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        isPlaying && currentNote != null
                                            ? 'PLAYING · ${currentNote.displayLabel}'
                                            : '${selectedScale.shortLabel.toUpperCase()} · ${selectedTempo.intervalMs}MS',
                                        style: const TextStyle(
                                          color: Color(0xFFF5EFEA),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  editorial.headline,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFFBF6F0),
                                    fontSize: 38,
                                    height: 0.96,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8,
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

                // 2. LEAD STATEMENT & TOMBOL AKSI PILL
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Column(
                    children: [
                      Text(
                        editorial.leadStatement,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFF3ECE6),
                          fontSize: 17,
                          height: 1.42,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: onTogglePlay,
                            icon: Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isPlaying ? 'PAUSE MUSIC' : 'LISTEN TO ARTIFACT',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFFBF6F0),
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.08),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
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
                                'SIMPAN ARSIP',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFE5DDD6),
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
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

                const SizedBox(height: 26),

                // 3. STRIP SPEKTRUM 16 KOLOM INTERAKTIF
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 22,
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
                                          color: Colors.white,
                                          width: 1.5,
                                        )
                                      : null,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '16-COLUMN SONIC SPECTRUM',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 10,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // 4. Q&A EDITORIAL SECTIONS (BISA DIBACA SAMBIL MUSIK BERMAIN)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          'Q & A',
                          style: TextStyle(
                            color: const Color(0xFFFBF6F0)
                                .withValues(alpha: 0.85),
                            fontSize: 22,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      ...editorial.sections.map((section) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section.question,
                                style: const TextStyle(
                                  color: Color(0xFFFBF6F0),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                section.answer,
                                style: TextStyle(
                                  color: const Color(0xFFEAE2DA)
                                      .withValues(alpha: 0.82),
                                  fontSize: 14,
                                  height: 1.58,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // 5. PULL QUOTE ATMOSFERIK
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 24,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: RadialGradient(
                        colors: [
                          editorial.glowColor.withValues(alpha: 0.24),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Text(
                      editorial.pullQuote,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFBF6F0),
                        fontSize: 20,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // 6. PANEL KONTROL MUSIK (SCALE & TEMPO + GANTI FOTO)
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
                                color: Color(0xFFD0C8C0),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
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
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Text(
                              'TEMPO',
                              style: TextStyle(
                                color: Color(0xFFD0C8C0),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const Spacer(),
                            _ChoiceStrip<PlaybackTempo>(
                              items: PlaybackTempo.values,
                              selected: selectedTempo,
                              labelBuilder: (t) => '${t.label} (${t.intervalMs}ms)',
                              onSelected: onChangeTempo,
                            ),
                          ],
                        ),
                        if (onPickCamera != null && onPickGallery != null) ...[
                          const SizedBox(height: 12),
                          Divider(
                            height: 1,
                            color: Colors.white.withValues(alpha: 0.1),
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
                                  label: const Text('Ambil Foto'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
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
                                  label: const Text('Pilih Galeri'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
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
                  note.dominantColor.withValues(alpha: 0.9),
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
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: Text(
              labelBuilder(item),
              style: TextStyle(
                color: active ? Colors.black : Colors.white70,
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
