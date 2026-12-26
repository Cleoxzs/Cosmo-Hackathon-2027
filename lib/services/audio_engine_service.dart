import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_midi_pro/flutter_midi_pro.dart';
import 'package:sound_generator/sound_generator.dart';
import 'package:sound_generator/waveTypes.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_note.dart';

/// Expressive 3-layer SoundFont audio engine (Lead + Ambient Pad/Choir + Subtle Percussion)
/// inspired by multi-stem arrangement principles.
class AudioEngineService {
  static const String soundfontAssetPath = 'assets/soundfont.sf2';

  final MidiPro _midiPro = MidiPro();
  int? _sfId;
  bool _midiReady = false;
  bool _fallbackReady = false;
  bool _isInitialized = false;

  final Map<int, int> _channelPrograms = {};
  final Map<int, List<int>> _activeMidiNotes = {};

  bool get isUsingFallback => !_midiReady;
  bool get isReady => _midiReady || _fallbackReady;

  String get engineStatusLabel {
    if (!_isInitialized) return 'Initializing audio...';
    if (_midiReady) return 'Real SoundFont (.sf2)';
    return 'Synth Fallback';
  }

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      await _midiPro.init(sampleRate: 44100, bufferSize: 128, polyphony: 48);
      final sfId = await _midiPro.loadSoundfontAsset(
        assetPath: soundfontAssetPath,
        bank: 0,
        program: 0,
      );
      _sfId = sfId;
      // Channel 0: Lead instrument
      await _midiPro.selectInstrument(sfId: sfId, channel: 0, program: 0);
      // Channel 1: Warm Ambient Choir / String Pad
      await _midiPro.selectInstrument(sfId: sfId, channel: 1, program: 52);
      // Channel 2: Deep Cello / Bass Drone
      await _midiPro.selectInstrument(sfId: sfId, channel: 2, program: 42);
      _channelPrograms[0] = 0;
      _channelPrograms[1] = 52;
      _channelPrograms[2] = 42;
      _midiReady = true;
    } catch (e) {
      debugPrint(
        'ArtifactTone: Failed to load $soundfontAssetPath ($e). Using fallback.',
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
      debugPrint('ArtifactTone: SoundGenerator init failed: $e');
    }
  }

  Future<void> selectInstrument(
    ArtifactInstrument instrument, {
    int channel = 0,
  }) async {
    if (!_isInitialized) {
      await init();
    }
    if (!_midiReady || _sfId == null || instrument.isPercussion) return;

    if (_channelPrograms[channel] != instrument.program) {
      await _midiPro.selectInstrument(
        sfId: _sfId!,
        channel: channel,
        bank: 0,
        program: instrument.program,
      );
      _channelPrograms[channel] = instrument.program;
    }
  }

  /// Plays an expressive multi-layered step:
  /// - Lead melody with gentle strummed grace-note if [note.chordNote] exists
  /// - Sustained warm Choir/Cello pad every 4 steps (when [withAccompaniment] is true)
  /// - Soft historical drum pulse on downbeats (when [withAccompaniment] is true)
  Future<void> playArtifactNote(
    ArtifactNote note, {
    ArtifactInstrument instrument = ArtifactInstrument.feltPiano,
    int channel = 0,
    int stepIndex = 0,
    bool withAccompaniment = true,
  }) async {
    if (!_isInitialized) {
      await init();
    }

    if (_midiReady && _sfId != null) {
      if (instrument.isPercussion && instrument.drumKeys.isNotEmpty) {
        await _stopChannelNotes(9);
        final idx = (note.brightness / 255.0 * (instrument.drumKeys.length - 1))
            .round()
            .clamp(0, instrument.drumKeys.length - 1);
        final drumKey = instrument.drumKeys[idx];
        await _midiPro.playNote(
          channel: 9,
          key: drumKey,
          velocity: note.velocity,
          sfId: _sfId!,
        );
        _activeMidiNotes[9] = [drumKey];
        return;
      }

      await selectInstrument(instrument, channel: channel);
      await _stopChannelNotes(channel);

      final played = <int>[];

      // Expressive strum/arpeggio: play warm chordNote slightly before lead melody.
      if (note.chordNote != null) {
        final chordVel = max(36, (note.velocity * 0.68).round());
        await _midiPro.playNote(
          channel: channel,
          key: note.chordNote!,
          velocity: chordVel,
          sfId: _sfId!,
        );
        played.add(note.chordNote!);
        await Future<void>.delayed(const Duration(milliseconds: 55));
      }

      await _midiPro.playNote(
        channel: channel,
        key: note.midiNote,
        velocity: note.velocity,
        sfId: _sfId!,
      );
      played.add(note.midiNote);
      _activeMidiNotes[channel] = played;

      // Accompaniment layers (only on primary channel 0 so Mix mode stays clean).
      if (withAccompaniment && channel == 0) {
        if (stepIndex % 4 == 0) {
          await _stopChannelNotes(1);
          await _stopChannelNotes(2);
          final rootKey = (note.midiNote - 12).clamp(36, 72);
          final fifthKey = (rootKey + 7).clamp(43, 79);

          await _midiPro.playNote(
            channel: 1,
            key: fifthKey,
            velocity: 42,
            sfId: _sfId!,
          );
          await _midiPro.playNote(
            channel: 2,
            key: rootKey,
            velocity: 50,
            sfId: _sfId!,
          );
          _activeMidiNotes[1] = [fifthKey];
          _activeMidiNotes[2] = [rootKey];
        }

        // Gentle frame-drum / percussion pulse on beats 0 and 8.
        if (stepIndex % 8 == 0) {
          await _midiPro.playNote(
            channel: 9,
            key: 41, // Low floor / frame drum resonance
            velocity: 44,
            sfId: _sfId!,
          );
          _activeMidiNotes[9] = [41];
        } else if (stepIndex % 8 == 4) {
          await _midiPro.playNote(
            channel: 9,
            key: 64, // Soft low conga / hand drum
            velocity: 36,
            sfId: _sfId!,
          );
          _activeMidiNotes[9] = [64];
        }
      }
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
