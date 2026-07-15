import 'dart:async';
import 'package:flutter/material.dart';

class PomodoroWidget extends StatefulWidget {
  const PomodoroWidget({super.key});

  @override
  State<PomodoroWidget> createState() => _PomodoroWidgetState();
}

class _PomodoroWidgetState extends State<PomodoroWidget> {
  static const int focusDuration = 25 * 60;
  static const int breakDuration = 5 * 60;

  bool _isFocusMode = true;
  bool _isRunning = false;
  int _secondsRemaining = focusDuration;
  Timer? _timer;

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_secondsRemaining > 0) {
          setState(() {
            _secondsRemaining--;
          });
        } else {
          _timer?.cancel();
          _switchMode();
        }
      });
    }
  }

  void _switchMode() {
    setState(() {
      _isFocusMode = !_isFocusMode;
      _secondsRemaining = _isFocusMode ? focusDuration : breakDuration;
      _isRunning = false;
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _secondsRemaining = _isFocusMode ? focusDuration : breakDuration;
    });
  }

  String get _timeString {
    final m = _secondsRemaining ~/ 60;
    final s = _secondsRemaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        _showPomodoroDialog();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: _isRunning 
              ? (_isFocusMode ? Colors.redAccent.withOpacity(0.2) : Colors.green.withOpacity(0.2)) 
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isRunning 
                ? (_isFocusMode ? Colors.redAccent : Colors.green) 
                : Theme.of(context).dividerColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isFocusMode ? Icons.local_fire_department : Icons.coffee,
              size: 16,
              color: _isRunning ? (_isFocusMode ? Colors.redAccent : Colors.green) : null,
            ),
            const SizedBox(width: 6),
            Text(
              _timeString,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: _isRunning ? (_isFocusMode ? Colors.redAccent : Colors.green) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPomodoroDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Pomodoro Odak Modu'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isFocusMode ? 'Çalışma Zamanı (25 dk)' : 'Mola Zamanı (5 dk)',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _timeString,
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow, size: 32),
                        color: _isRunning ? Colors.orange : Colors.green,
                        onPressed: () {
                          _toggleTimer();
                          setDialogState(() {});
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 32),
                        onPressed: () {
                          _resetTimer();
                          setDialogState(() {});
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next, size: 32),
                        onPressed: () {
                          _switchMode();
                          setDialogState(() {});
                        },
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Kapat'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
