import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/voice_service.dart';

class VoiceSettingsScreen extends StatefulWidget {
  const VoiceSettingsScreen({super.key});

  @override
  State<VoiceSettingsScreen> createState() => _VoiceSettingsScreenState();
}

class _VoiceSettingsScreenState extends State<VoiceSettingsScreen> {
  final VoiceService _voice = VoiceService();

  late bool _enabled;
  late String _gender;
  late double _rate;
  late double _pitch;
  late double _volume;
  bool _isTesting = false;

  @override
  void initState() {
    super.initState();
    _enabled = _voice.isEnabled;
    _gender = _voice.gender;
    _rate = _voice.rate;
    _pitch = _voice.pitch;
    _volume = _voice.volume;
  }

  Future<void> _testVoice() async {
    setState(() => _isTesting = true);
    await _voice.setRate(_rate);
    await _voice.setPitch(_pitch);
    await _voice.setVolume(_volume);
    await _voice.setGender(_gender);
    await _voice.testVoice();
    if (mounted) setState(() => _isTesting = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Notifications'),
        actions: [
          TextButton.icon(
            onPressed: _isTesting ? null : _testVoice,
            icon: _isTesting
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: primary,
                    ),
                  )
                : const Icon(Icons.play_circle_outline),
            label: Text(_isTesting ? 'Speaking…' : 'Test Voice'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Enable/Disable Card ──────────────────────────────────────
          _buildCard(
            context,
            child: SwitchListTile(
              secondary: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.record_voice_over, color: primary),
              ),
              title: Text('Voice Notifications',
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
              subtitle: Text(
                'Speak reminders aloud using Text-to-Speech',
                style: GoogleFonts.inter(fontSize: 12),
              ),
              value: _enabled,
              onChanged: (val) async {
                await _voice.setEnabled(val);
                setState(() => _enabled = val);
              },
            ),
          ),

          if (_enabled) ...[
            const SizedBox(height: 16),

            // ── Voice Gender ─────────────────────────────────────────
            _buildCard(
              context,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.person_outline, color: primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text('Voice Gender',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            )),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _genderChip('Female', Icons.face, primary),
                        const SizedBox(width: 10),
                        _genderChip('Male', Icons.face_2, primary),
                        const SizedBox(width: 10),
                        _genderChip('System', Icons.settings, primary),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Sliders Card ─────────────────────────────────────────
            _buildCard(
              context,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildSlider(
                      context,
                      icon: Icons.speed,
                      label: 'Voice Speed',
                      value: _rate,
                      min: 0.1,
                      max: 2.0,
                      divisions: 19,
                      valueLabel: '${_rate.toStringAsFixed(1)}x',
                      onChanged: (v) async {
                        await _voice.setRate(v);
                        setState(() => _rate = v);
                      },
                    ),
                    const Divider(height: 24),
                    _buildSlider(
                      context,
                      icon: Icons.tune,
                      label: 'Voice Pitch',
                      value: _pitch,
                      min: 0.5,
                      max: 2.0,
                      divisions: 15,
                      valueLabel: _pitch.toStringAsFixed(1),
                      onChanged: (v) async {
                        await _voice.setPitch(v);
                        setState(() => _pitch = v);
                      },
                    ),
                    const Divider(height: 24),
                    _buildSlider(
                      context,
                      icon: Icons.volume_up,
                      label: 'Voice Volume',
                      value: _volume,
                      min: 0.0,
                      max: 1.0,
                      divisions: 10,
                      valueLabel: '${(_volume * 100).round()}%',
                      onChanged: (v) async {
                        await _voice.setVolume(v);
                        setState(() => _volume = v);
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Sample Messages ──────────────────────────────────────
            _buildCard(
              context,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sample Reminders',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: theme.colorScheme.primary,
                        )),
                    const SizedBox(height: 12),
                    ..._samplePhrases.map((phrase) => _samplePhraseTile(phrase, primary)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Test Button ──────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isTesting ? null : _testVoice,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(
                  _isTesting ? 'Speaking…' : 'Test Voice Now',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static const List<String> _samplePhrases = [
    "Good morning! Time to wake up.",
    "Your task 'AI Assignment' starts now.",
    "You have a meeting in 15 minutes.",
    "Time to drink some water.",
    "Take a short break.",
    "Don't forget your workout.",
    "Time to sleep. Good night!",
  ];

  Widget _samplePhraseTile(String phrase, Color primary) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.mic_outlined, color: primary, size: 18),
      title: Text(
        '"$phrase"',
        style: GoogleFonts.inter(fontSize: 13, fontStyle: FontStyle.italic),
      ),
      onTap: () => VoiceService().speak(phrase),
    );
  }

  Widget _genderChip(String label, IconData icon, Color primary) {
    final selected = _gender.toLowerCase() == label.toLowerCase();
    return Expanded(
      child: GestureDetector(
        onTap: () async {
          await _voice.setGender(label.toLowerCase());
          setState(() => _gender = label.toLowerCase());
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? primary.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? primary : Colors.grey.withValues(alpha: 0.3),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: selected ? primary : Colors.grey, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight:
                      selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? primary : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlider(
    BuildContext context, {
    required IconData icon,
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String valueLabel,
    required ValueChanged<double> onChanged,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: primary),
            const SizedBox(width: 10),
            Text(label,
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w500, fontSize: 14)),
            const Spacer(),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(valueLabel,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: primary,
                    fontSize: 13,
                  )),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, {required Widget child}) {
    return Card(
      margin: EdgeInsets.zero,
      child: child,
    );
  }
}
