/// 24 instrumen musik nyata yang dipetakan ke General MIDI SoundFont (TimGM6mb.sf2).
enum ArtifactInstrument {
  feltPiano(
    label: 'Piano (Felt / Soft)',
    region: 'Classical',
    program: 0,
  ),
  harp(
    label: 'Harp (Celtic / Orchestral)',
    region: 'European',
    program: 46,
  ),
  lyre(
    label: 'Lyre',
    region: 'Ancient Mediterranean',
    program: 46,
  ),
  lute(
    label: 'Lute',
    region: 'Renaissance',
    program: 24,
  ),
  violin(
    label: 'Violin / Strings',
    region: 'Classical',
    program: 40,
  ),
  cello(
    label: 'Cello',
    region: 'Classical',
    program: 42,
  ),
  flute(
    label: 'Flute',
    region: 'Orchestral',
    program: 73,
  ),
  recorder(
    label: 'Recorder',
    region: 'Medieval / Baroque',
    program: 74,
  ),
  ney(
    label: 'Ney',
    region: 'Middle Eastern',
    program: 75,
  ),
  hurdyGurdy(
    label: 'Hurdy-Gurdy',
    region: 'Medieval Folk',
    program: 109,
  ),
  guzheng(
    label: 'Guzheng',
    region: 'East Asian',
    program: 15,
  ),
  koto(
    label: 'Koto',
    region: 'Japanese',
    program: 107,
  ),
  erhu(
    label: 'Erhu',
    region: 'Chinese',
    program: 110,
  ),
  shakuhachi(
    label: 'Shakuhachi',
    region: 'Japanese',
    program: 77,
  ),
  gamelan(
    label: 'Gamelan',
    region: 'Indonesian',
    program: 12,
  ),
  sulingBambu(
    label: 'Suling Bambu',
    region: 'Indonesian',
    program: 75,
  ),
  trumpet(
    label: 'Trumpet',
    region: 'Brass',
    program: 56,
  ),
  frenchHorn(
    label: 'French Horn',
    region: 'Brass',
    program: 60,
  ),
  ambientChoir(
    label: 'Ambient Drone / Choir',
    region: 'Atmospheric',
    program: 52,
  ),
  timpani(
    label: 'Timpani',
    region: 'Orchestral Percussion',
    program: 47,
  ),
  taikoDrum(
    label: 'Taiko Drum',
    region: 'Japanese Percussion',
    program: 116,
  ),
  frameDrum(
    label: 'Frame Drum',
    region: 'Ancient Percussion',
    program: 0,
    isPercussion: true,
    drumKeys: [41, 43, 45, 64],
  ),
  darbuka(
    label: 'Darbuka',
    region: 'Middle Eastern Percussion',
    program: 0,
    isPercussion: true,
    drumKeys: [60, 61, 62, 63],
  ),
  snareDrum(
    label: 'Snare Drum',
    region: 'Marching Percussion',
    program: 0,
    isPercussion: true,
    drumKeys: [38, 40, 37],
  );

  const ArtifactInstrument({
    required this.label,
    required this.region,
    required this.program,
    this.isPercussion = false,
    this.drumKeys = const [],
  });

  final String label;
  final String region;
  final int program;
  final bool isPercussion;
  final List<int> drumKeys;
}
