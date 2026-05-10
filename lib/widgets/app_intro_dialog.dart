import 'package:flutter/material.dart';

/// App Intro Dialog — Demo Mode
///
/// A 3-step welcome dialog shown every login (session-only, no persistence).
/// Manages its own step state internally.
/// Closes on Skip or Get Started.
class AppIntroDialog extends StatefulWidget {
  /// Called when the dialog is dismissed (Skip or Get Started).
  final VoidCallback? onDismissed;

  const AppIntroDialog({super.key, this.onDismissed});

  @override
  State<AppIntroDialog> createState() => _AppIntroDialogState();
}

class _AppIntroDialogState extends State<AppIntroDialog> {
  int _step = 1;
  static const int _totalSteps = 3;

  void _next() {
    if (_step < _totalSteps) {
      setState(() => _step++);
    }
  }

  void _dismiss() {
    widget.onDismissed?.call();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      title: Row(
        children: [
          _stepIcon(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _stepTitle(),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            _stepBody(),
            style:
                TextStyle(fontSize: 14, color: Colors.grey[700], height: 1.5),
          ),
          const SizedBox(height: 20),
          // Step indicator dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_totalSteps, (i) {
              final active = i + 1 == _step;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 20 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color:
                      active ? const Color(0xFF3F51B5) : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _dismiss,
          child: const Text('Skip', style: TextStyle(color: Colors.grey)),
        ),
        if (_step < _totalSteps)
          ElevatedButton(
            onPressed: _next,
            child: const Text('Next'),
          )
        else
          ElevatedButton(
            onPressed: _dismiss,
            child: const Text('Get Started'),
          ),
      ],
    );
  }

  Widget _stepIcon() {
    final icons = [Icons.school, Icons.explore, Icons.rocket_launch];
    final colors = [
      const Color(0xFF3F51B5),
      const Color(0xFF26A69A),
      const Color(0xFF4CAF50),
    ];
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colors[_step - 1].withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icons[_step - 1], color: colors[_step - 1], size: 22),
    );
  }

  String _stepTitle() {
    switch (_step) {
      case 1:
        return 'Welcome to the Training App';
      case 2:
        return 'How to Navigate';
      case 3:
      default:
        return 'Start Your Learning';
    }
  }

  String _stepBody() {
    switch (_step) {
      case 1:
        return 'This app guides you through your assigned training programme. '
            'Complete each module, pass the assessment, and earn your certificate.';
      case 2:
        return '🏠  Home — Overview of today\'s training\n'
            '📚  Training — Access your assigned modules\n'
            '📊  Progress — Track your learning progress\n'
            '📝  Assessment — Take module tests after completion';
      case 3:
      default:
        return 'You\'re all set! Work through each module at your own pace. '
            'Your progress is saved automatically. Good luck! 🎉';
    }
  }
}
