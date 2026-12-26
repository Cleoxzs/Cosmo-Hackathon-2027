import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../models/artifact_note.dart';
import 'glass_panel.dart';

/// Area preview foto artefak dengan garis scanner vertikal bercahaya
/// dan indikator step/nada/warna dominan.
class ScannerPreview extends StatelessWidget {
  const ScannerPreview({
    super.key,
    required this.imagePath,
    required this.notes,
    required this.activeStep,
    required this.isPlaying,
    required this.tempoMs,
    required this.isAnalyzing,
    required this.onLoadDemoPattern,
  });

  final String? imagePath;
  final List<ArtifactNote> notes;
  final int activeStep;
  final bool isPlaying;
  final int tempoMs;
  final bool isAnalyzing;
  final VoidCallback onLoadDemoPattern;

  @override
  Widget build(BuildContext context) {
    final hasData = notes.isNotEmpty;
    final currentNote =
        hasData && activeStep >= 0 && activeStep < notes.length
            ? notes[activeStep]
            : null;

    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF161616),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        clipBehavior: Clip.antiAlias,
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
                // Background: foto artefak atau visualisasi spektrum warna jika mode demo.
                if (imagePath != null)
                  Image.file(
                    File(imagePath!),
                    fit: BoxFit.cover,
                  )
                else if (hasData)
                  _ColorColumnsBackdrop(notes: notes)
                else
                  _EmptyScannerState(onLoadDemoPattern: onLoadDemoPattern),

                // Vignette halus agar indikator & garis scanner kontras.
                if (hasData)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),

                // Garis scanner vertikal dengan efek glow putih tipis.
                if (hasData && activeStep >= 0)
                  AnimatedPositioned(
                    duration: Duration(
                      milliseconds: isPlaying ? (tempoMs * 0.85).round() : 220,
                    ),
                    curve: Curves.easeOutCubic,
                    left: (scannerX - 1.5).clamp(0.0, width - 3.0),
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.75),
                            blurRadius: 14,
                            spreadRadius: 2,
                          ),
                          BoxShadow(
                            color: (currentNote?.dominantColor ?? Colors.white)
                                .withValues(alpha: 0.5),
                            blurRadius: 22,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),

                // Indikator visual kecil di pojok bawah (step, nada, warna dominan).
                if (hasData)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: GlassPanel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      borderRadius: 12,
                      opacity: 0.14,
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: currentNote?.dominantColor ??
                                  Colors.white24,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.7),
                                width: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            activeStep >= 0
                                ? 'Step ${(activeStep + 1).toString().padLeft(2, '0')}/${notes.length}'
                                : 'Siap diputar',
                            style: const TextStyle(
                              color: Color(0xFFD0D0D0),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            currentNote?.displayLabel ?? '—',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                if (isAnalyzing)
                  Container(
                    color: Colors.black.withValues(alpha: 0.65),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Mengekstrak spektrum artefak...',
                            style: TextStyle(
                              color: Color(0xFFD0D0D0),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ColorColumnsBackdrop extends StatelessWidget {
  const _ColorColumnsBackdrop({required this.notes});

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
                  note.dominantColor.withValues(alpha: 0.85),
                  note.dominantColor.withValues(alpha: 0.35),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _EmptyScannerState extends StatelessWidget {
  const _EmptyScannerState({required this.onLoadDemoPattern});

  final VoidCallback onLoadDemoPattern;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.qr_code_scanner_rounded,
              size: 42,
              color: Colors.white.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 12),
            const Text(
              'Potret atau unggah artefak koleksi',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFE0E0E0),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Warna dan kecerahan akan dipindai menjadi alunan pentatonik.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.48),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: onLoadDemoPattern,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Muat Contoh Spektrum',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
