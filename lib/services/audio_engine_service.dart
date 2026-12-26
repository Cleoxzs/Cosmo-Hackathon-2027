import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_midi_pro/flutter_midi_pro.dart';
import 'package:sound_generator/sound_generator.dart';
import 'package:sound_generator/waveTypes.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_note.dart';

/// Slow, warm "Old-Tone + Reverb" SoundFont audio engine:
/// - Channel 0: Lead instrument in a warm mid-low register
/// - Channel 3: Soft dual-tap reverb echo reflections (+190ms, +390ms)
/// - Channel 1 & 2: Sustained Ambient Choir & Cello drone
/// - Channel 9: Subtle Frame Drum pulse
class AudioEngineService {
  static const String soundfontAssetPath = 'assets/soundfont.sf2';
  static const int fixedSlowStepMs = 860;

  final MidiPro _midiPro = MidiPro();
  int? _sfId;
  bool _midiReady = false;
  bool _fallbackReady = false;
  bool _isInitialized = false;
  int _playbackSession = 0;

  final Map<int, int> _channelPrograms = {};
  final Map<int, List<int>> _activeMidiNotes = {};

  bool get isUsingFallback => !_midiReady;
  bool get isReady => _midiReady || _fallbackReady;

  String get engineStatusLabel {
    if (!_isInitialized) return 'Initializing audio...';
    if (_midiReady) return 'Old-Tone SoundFont · Reverb';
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
      await _midiPro.selectInstrument(sfId: sfId, channel: 0, program: 0);
      await _midiPro.selectInstrument(sfId: sfId, channel: 1, program: 52);
      await _midiPro.selectInstrument(sfId: sfId, channel: 2, program: 42);
      await _midiPro.selectInstrument(sfId: sfId, channel: 3, program: 0);
      _channelPrograms[0] = 0;
      _channelPrograms[1] = 52;
      _channelPrograms[2] = 42;
      _channelPrograms[3] = 0;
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
      SoundGenerator.setVolume(0.24);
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

    // Mirror lead instrument onto reverb-tail channel 3.
    if (channel == 0 && _channelPrograms[3] != instrument.program) {
      await _midiPro.selectInstrument(
        sfId: _sfId!,
        channel: 3,
        bank: 0,
        program: instrument.program,
      );
      _channelPrograms[3] = instrument.program;
    }
  }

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

    final session = _playbackSession;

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
          velocity: min(80, note.velocity),
          sfId: _sfId!,
        );
        _activeMidiNotes[9] = [drumKey];
        return;
      }

      await selectInstrument(instrument, channel: channel);
      await _stopChannelNotes(channel);

      // Warm "old-tone" register (-5 semitones) & gentle vintage velocity (42-82).
      final warmLeadKey = (note.midiNote - 5).clamp(40, 76);
      final warmVel = (42 + ((note.velocity - 50) / 60.0) * 40).round().clamp(
            42,
            82,
          );
      final played = <int>[];

      if (note.chordNote != null) {
        final warmChordKey = (note.chordNote! - 5).clamp(36, 72);
        final chordVel = max(32, (warmVel * 0.65).round());
        await _midiPro.playNote(
          channel: channel,
          key: warmChordKey,
          velocity: chordVel,
          sfId: _sfId!,
        );
        played.add(warmChordKey);
        await Future<void>.delayed(const Duration(milliseconds: 70));
        if (session != _playbackSession) return;
      }

      await _midiPro.playNote(
        channel: channel,
        key: warmLeadKey,
        velocity: warmVel,
        sfId: _sfId!,
      );
      played.add(warmLeadKey);
      _activeMidiNotes[channel] = played;

      // Dual-tap reverb echo tail on channel 3 for spacious museum acoustics.
      if (channel == 0) {
        _scheduleReverbTail(
          key: warmLeadKey,
          baseVel: warmVel,
          session: session,
        );
      }

      if (withAccompaniment && channel == 0) {
        if (stepIndex % 4 == 0) {
          await _stopChannelNotes(1);
          await _stopChannelNotes(2);
          final rootKey = (warmLeadKey - 12).clamp(36, 65);
          final fifthKey = (rootKey + 7).clamp(43, 72);

          await _midiPro.playNote(
            channel: 1,
            key: fifthKey,
            velocity: 38,
            sfId: _sfId!,
          );
          await _midiPro.playNote(
            channel: 2,
            key: rootKey,
            velocity: 46,
            sfId: _sfId!,
          );
          _activeMidiNotes[1] = [fifthKey];
          _activeMidiNotes[2] = [rootKey];
        }

        if (stepIndex % 8 == 0) {
          await _midiPro.playNote(
            channel: 9,
            key: 41,
            velocity: 38,
            sfId: _sfId!,
          );
          _activeMidiNotes[9] = [41];
        } else if (stepIndex % 8 == 4) {
          await _midiPro.playNote(
            channel: 9,
            key: 64,
            velocity: 32,
            sfId: _sfId!,
          );
          _activeMidiNotes[9] = [64];
        }
      }
      return;
    }

    if (_fallbackReady) {
      final warmKey = (note.midiNote - 5).clamp(40, 76);
      final freq = _midiToFrequency(warmKey);
      final vol = (note.velocity / 127.0 * 0.28).clamp(0.10, 0.30);
      SoundGenerator.setFrequency(freq);
      SoundGenerator.setVolume(vol);
      SoundGenerator.play();
    }
  }

  void _scheduleReverbTail({
    required int key,
    required int baseVel,
    required int session,
  }) {
    unawaited(() async {
      await Future<void>.delayed(const Duration(milliseconds: 210));
      if (session != _playbackSession || !_midiReady || _sfId == null) return;
      await _stopChannelNotes(3);
      final echo1Vel = max(18, (baseVel * 0.42).round());
      await _midiPro.playNote(
        channel: 3,
        key: key,
        velocity: echo1Vel,
        sfId: _sfId!,
      );
      _activeMidiNotes[3] = [key];

      await Future<void>.delayed(const Duration(milliseconds: 240));
      if (session != _playbackSession || !_midiReady || _sfId == null) return;
      final echo2Vel = max(12, (baseVel * 0.22).round());
      await _midiPro.playNote(
        channel: 3,
        key: key,
        velocity: echo2Vel,
        sfId: _sfId!,
      );
    }());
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
    _playbackSession++;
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
