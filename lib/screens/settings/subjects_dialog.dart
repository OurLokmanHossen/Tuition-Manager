import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import '../today/note_sheet.dart' show addSubject;

// The teacher's subjects, each with a remove button, and a way to add one.
class SubjectsDialog extends StatefulWidget {
  const SubjectsDialog({
    super.key,
    required this.userId,
    required this.subjects,
  });

  final String userId;
  final List<String> subjects; // shown until the saved list loads

  @override
  State<SubjectsDialog> createState() => _SubjectsDialogState();
}

class _SubjectsDialogState extends State<SubjectsDialog> {
  late final _subjects = scheduleStore.subjects(widget.userId);

  void _remove(String subject) => saveInBackground(
    context,
    scheduleStore.removeSubject(widget.userId, subject),
    '$subject removed from your subjects.',
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _subjects,
      initialData: widget.subjects,
      builder: (context, snapshot) {
        final subjects = snapshot.data ?? widget.subjects;
        return AppDialog(
          title: 'Your subjects',
          left: BigButton(
            'Add a subject',
            style: BigButtonStyle.outline,
            onPressed: () => addSubject(context, widget.userId, subjects),
          ),
          right: BigButton(
            'Done',
            onPressed: () => Navigator.of(context).pop(),
          ),
          child: Column(
            children: [
              for (final subject in subjects)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        subject,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove $subject',
                      onPressed: () => _remove(subject),
                      icon: const AppIcon(
                        'trash',
                        size: 20,
                        color: AppColors.statusError,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
