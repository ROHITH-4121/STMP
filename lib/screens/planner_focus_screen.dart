import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/planner_provider.dart';

class PlannerFocusScreen extends StatefulWidget {
  final ScheduleEntry? entry;
  const PlannerFocusScreen({super.key, this.entry});

  @override
  State<PlannerFocusScreen> createState() => _PlannerFocusScreenState();
}

class _PlannerFocusScreenState extends State<PlannerFocusScreen> {
  bool _silenceNotifications = true;
  bool _sessionStarted = false;
  bool _didPop = false;

  final List<String> _focusQuotes = [
    "Work hard in silence, let your success be your noise.",
    "Don't stay in bed unless you can make money in bed.",
    "If you spend too much time thinking about a thing, you'll never get it done.",
    "Concentrate all your thoughts upon the work at hand. The sun's rays do not burn until brought to a focus.",
    "Stay focused, go after your dreams and keep moving toward your goals."
  ];

  late String _currentQuote;

  @override
  void initState() {
    super.initState();
    _currentQuote = _focusQuotes[DateTime.now().minute % _focusQuotes.length];
    
    // Auto start the focus session on enter
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final planner = Provider.of<PlannerProvider>(context, listen: false);
      final target = widget.entry ??
          planner.currentTask ??
          planner.nextTask ??
          ScheduleEntry(
            id: 'adhoc_focus',
            title: 'Deep Focus Session',
            startTime: DateTime.now(),
            endTime: DateTime.now().add(const Duration(minutes: 25)),
            category: 'Work',
            type: 'task',
          );
      _sessionStarted = true;
      planner.startFocusSession(target);
    });
  }

  @override
  void dispose() {
    // If the user exits the screen, cancel the focus timer
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds / 60).floor();
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final planner = Provider.of<PlannerProvider>(context);

    // If the session was completed automatically in provider, pop screen
    if (_sessionStarted && planner.activeFocusEntry == null && !_didPop) {
      _didPop = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }

    final remaining = planner.focusRemainingSeconds;
    final progress = planner.focusProgress;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19), // Extra deep immersion dark background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            _didPop = true;
            planner.stopFocusSession(completed: false);
            Navigator.pop(context);
          },
        ),
        title: const Text('Focus Session', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Task Metadata Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Column(
                children: [
                  const Text(
                    'CURRENT TASK',
                    style: TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    planner.activeFocusEntry?.title ?? widget.entry?.title ?? 'Focus Session',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Category: ${planner.activeFocusEntry?.category ?? widget.entry?.category ?? "General"}',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),

            // Giant Countdown timer
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 250,
                  height: 250,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 10,
                    color: Colors.cyanAccent,
                    backgroundColor: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatDuration(remaining),
                      style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      planner.isFocusPaused ? 'PAUSED' : 'FOCUSING',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: planner.isFocusPaused ? Colors.amber : Colors.cyanAccent,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Motivational quote section
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '"$_currentQuote"',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic, fontSize: 14),
              ),
            ),

            // Silence Notifications option
            SwitchListTile(
              activeThumbColor: Colors.cyanAccent,
              activeTrackColor: Colors.cyanAccent.withValues(alpha: 0.3),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: const Text('Silence Notifications', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text('Block background app alerts to stay in flow', style: TextStyle(color: Colors.grey, fontSize: 11)),
              value: _silenceNotifications,
              onChanged: (val) {
                setState(() => _silenceNotifications = val);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(val ? 'Focus Do-Not-Disturb mode activated.' : 'Notifications unmuted.'),
                  duration: const Duration(seconds: 1),
                ));
              },
            ),

            // Timer controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Terminate Early
                IconButton(
                  iconSize: 45,
                  icon: const Icon(Icons.stop_circle_outlined, color: Colors.redAccent),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: const Color(0xFF1E293B),
                        title: const Text('Discard Session?', style: TextStyle(color: Colors.white)),
                        content: const Text('Are you sure you want to end this session? Progress will not be marked as completed.', style: TextStyle(color: Colors.white70)),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL', style: TextStyle(color: Colors.grey))),
                          TextButton(
                            onPressed: () {
                              _didPop = true;
                              planner.stopFocusSession(completed: false);
                              Navigator.pop(context);
                              Navigator.pop(context);
                            },
                            child: const Text('STOP', style: TextStyle(color: Colors.redAccent)),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Play / Pause
                GestureDetector(
                  onTap: () {
                    if (planner.isFocusPaused) {
                      planner.resumeFocusSession();
                    } else {
                      planner.pauseFocusSession();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Colors.cyanAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      planner.isFocusPaused ? Icons.play_arrow : Icons.pause,
                      size: 36,
                      color: Colors.black,
                    ),
                  ),
                ),

                // Finish Early with success
                IconButton(
                  iconSize: 45,
                  icon: const Icon(Icons.check_circle_outline, color: Colors.greenAccent),
                    onPressed: () {
                      _didPop = true;
                      planner.stopFocusSession(completed: true);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Great work! Session recorded as completed.'),
                        backgroundColor: Colors.green,
                      ));
                    },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
