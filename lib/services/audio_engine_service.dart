import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_midi_pro/flutter_midi_pro.dart';
import 'package:sound_generator/sound_generator.dart';
import 'package:sound_generator/waveTypes.dart';
import '../models/artifact_note.dart';

/// Mengelola pemutaran nada ambient menggunakan flutter_midi_pro (.sf2)
/// dengan fallback otomatis ke SoundGenerator jika assets/soundfont.sf2 belum tersedia.
class AudioEngineService {
  static const String soundfontAssetPath = 'assets/soundfont.sf2';

  final MidiPro _midiPro = MidiPro();
  int? _sfId;
  bool _midiReady = false;
  bool _fallbackReady = false;
  bool _isInitialized = false;

  // Catatan MIDI aktif per channel agar bisa dihentikan bersih saat ganti step/stop.
  final Map<int, List<int>> _activeMidiNotes = {};

  bool get isUsingFallback => !_midiReady;
  bool get isReady => _midiReady || _fallbackReady;

  String get engineStatusLabel {
    if (!_isInitialized) return 'Audio belum siap';
    if (_midiReady) return 'MIDI SoundFont (.sf2) aktif';
    return 'Synth Fallback aktif (SoundGenerator)';
  }

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      await _midiPro.init(sampleRate: 44100, bufferSize: 128, polyphony: 32);
      final sfId = await _midiPro.loadSoundfontAsset(
        assetPath: soundfontAssetPath,
        bank: 0,
        program: 0,
      );
      _sfId = sfId;
      // Channel 0 & 1 untuk mendukung layer / mix 2 artefak sekaligus.
      await _midiPro.selectInstrument(sfId: sfId, channel: 0, program: 0);
      await _midiPro.selectInstrument(sfId: sfId, channel: 1, program: 0);
      _midiReady = true;
    } catch (e) {
      debugPrint(
        'ArtifactTone: SoundFont ($soundfontAssetPath) tidak ditemukan atau gagal dimuat ($e). '
        'Menggunakan fallback SoundGenerator.',
      );
      await _initFallbackSynth();
    }

    _isInitialized = true;
  }

  Future<void> _initFallbackSynth() async {
    try {
      await SoundGenerator.init(44100);
      SoundGenerator.setWaveType(waveTypes.SINUSOIDAL);
      SoundGenerator.setVolume(0.28);
      SoundGenerator.setCleanStart(true);
      _fallbackReady = true;
    } catch (e) {
      debugPrint('ArtifactTone: Gagal inisialisasi SoundGenerator: $e');
    }
  }

  /// Memainkan satu langkah [ArtifactNote] pada [channel] (0 atau 1).
  Future<void> playArtifactNote(
    ArtifactNote note, {
    int channel = 0,
  }) async {
    if (!_isInitialized) {
      await init();
    }

    if (_midiReady && _sfId != null) {
      await _stopChannelNotes(channel);
      final played = <int>[note.midiNote];
      await _midiPro.playNote(
        channel: channel,
        key: note.midiNote,
        velocity: note.velocity,
        sfId: _sfId!,
      );

      if (note.chordNote != null) {
        final chordVel = max(35, (note.velocity * 0.72).round());
        await _midiPro.playNote(
          channel: channel,
          key: note.chordNote!,
          velocity: chordVel,
          sfId: _sfId!,
        );
        played.add(note.chordNote!);
      }
      _activeMidiNotes[channel] = played;
      return;
    }

    if (_fallbackReady) {
      final freq = _midiToFrequency(note.midiNote);
      final vol = (note.velocity / 127.0 * 0.35).clamp(0.12, 0.38);
      SoundGenerator.setFrequency(freq);
      SoundGenerator.setVolume(vol);
      SoundGenerator.play();
    }
  }

  Future<void> _stopChannelNotes(int channel) async {
    if (!_midiReady || _sfId == null) return;
    final notes = _activeMidiNotes.remove(channel);
    if (notes == null) return;

    for (final key in notes) {
      try {
        await _midiPro.stopNote(channel: channel, key: key, sfId: _sfId!);
      } catch (_) {}
    }
  }

  Future<void> stopAll() async {
    if (_midiReady && _sfId != null) {
      final channels = _activeMidiNotes.keys.toList();
      for (final ch in channels) {
        await _stopChannelNotes(ch);
      }
    }
    if (_fallbackReady) {
      try {
        SoundGenerator.stop();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    await stopAll();
    if (_midiReady) {
      try {
        await _midiPro.dispose();
      } catch (_) {}
    }
    if (_fallbackReady) {
      try {
        SoundGenerator.release();
      } catch (_) {}
    }
    _isInitialized = false;
    _midiReady = false;
    _fallbackReady = false;
  }

  double _midiToFrequency(int midiNote) {
    return 440.0 * pow(2.0, (midiNote - 69) / 12.0);
  }
}
