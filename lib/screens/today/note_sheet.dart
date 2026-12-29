import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_widgets.dart';
import 'class_sheets.dart';
import 'today_plan.dart';

// Paper details, not Figma styles.

// Always offered under the note. Others are added with '+ Subject'.
const _defaultSubjects = [
  'Math',
  'Physics',
  'Chemistry',
  'Biology',
  'Higher Math',
  'English',
  'Bangla',
  'ICT',
];

// Asks for a subject and saves it, unless it is one of [known].
// Returns its name, or null on Cancel. Also used by the Profile tab.
Future<String?> addSubject(
  BuildContext context,
  String userId,
  List<String> known,
) async {
  final typed = await askText(
    context,
    title: 'Add a subject',
    label: 'Subject name',
    action: 'Add',
    emptyError: 'Enter a subject.',
    maxLength: 30,
    hint: 'e.g. Biology',
  );
  if (typed == null || !context.mounted) return null;
  // 'math' is the same as 'Math'.
  final same = known.where((s) => s.toLowerCase() == typed.toLowerCase());
  if (same.isNotEmpty) return same.first;
  saveInBackground(
    context,
    scheduleStore.addSubject(userId, typed),
    '$typed added to your subjects.',
  );
  return typed;
}

// S21: tap a subject, then write the topic: 'Math — Algebra, chapter 4'.
// Returns the new note ('' when cleared), or null when closed.
Future<String?> showNoteSheet(
  BuildContext context,
  TodayClass item,
  String userId,
) => showClassSheet<String>(
  context,
  _NoteSheet(item, userId),
  color: AppColors.brandPrimary,
);

class _NoteSheet extends StatefulWidget {
  const _NoteSheet(this.item, this.userId);

  final TodayClass item;
  final String userId;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  static const _maxLength = 240;

  late final _note = _NoteController(widget.item.record.note);
  late final _subjects = scheduleStore.subjects(widget.userId);
  final _focus = FocusNode();

  @override
  void dispose() {
    _note.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool _hasSubject(String subject) =>
      _note.text.split('\n').any((line) => line.startsWith('$subject —'));

  // Starts a new line 'Math — '. If the note already has that subject,
  // only puts the cursor at the end of its line.
  void _writeSubject(String subject) {
    _focus.requestFocus();
    final lines = _note.text.split('\n');
    final i = lines.indexWhere((line) => line.startsWith('$subject —'));
    if (i >= 0) {
      final end = lines.take(i + 1).join('\n').length;
      _note.selection = TextSelection.collapsed(offset: end);
      return;
    }
    final before = _note.text.trimRight();
    final next = before.isEmpty ? '$subject — ' : '$before\n$subject — ';
    if (next.length > _maxLength) return;
    _note.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  // The + button: saves a new subject for next time and starts its line.
  Future<void> _addSubject(List<String> subjects) async {
    final subject = await addSubject(context, widget.userId, subjects);
    if (subject != null && mounted) _writeSubject(subject);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: widget.item.student.name,
          subtitle: dayAndTime(widget.item.record.day, widget.item.time),
          onGreen: true,
        ),
        const SizedBox(height: 26),
        _buildPage(),
        const SizedBox(height: 18),
        _buildSubjects(),
      ],
    );
  }

  // The notebook page, with Save in its cut-out corner.
  Widget _buildPage() {
    const save = Size(132, 60);
    const gap = 8.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipPath(
          clipper: CutCorner(Size(save.width + gap, save.height + gap)),
          child: Container(
            color: AppColors.surfaceWhite,
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
            child: Column(
              children: [
                _buildField(),
                const SizedBox(height: 18),
                SizedBox(
                  height: save.height + gap,
                  child: Padding(
                    padding: EdgeInsets.only(right: save.width + gap - 4),
                    child: _buildCount(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Positioned(left: 24, right: 24, top: -11, child: _Rings()),
        Positioned(
          right: 0,
          bottom: 0,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(_note.text.trim()),
            style: FilledButton.styleFrom(
              minimumSize: save, // the app theme's buttons are full width
              fixedSize: save,
              backgroundColor: AppColors.brandMintSoft,
              foregroundColor: AppColors.brandPrimaryDark,
              shape: const StadiumBorder(),
              textStyle: AppTextStyles.titleBase,
            ),
            child: const FittedBox(
              child: Row(
                spacing: 8,
                children: [Icon(Icons.check_rounded, size: 22), Text('Save')],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildField() {
    const size = 17.0;
    const lineHeight = 38 / size;
    final style = AppTextStyles.bodyLarge.copyWith(
      fontSize: size,
      letterSpacing: 0,
      color: AppColors.textPrimary,
    );
    return CustomPaint(
      painter: _RuledLines(
        MediaQuery.textScalerOf(context).scale(size) * lineHeight,
      ),
      child: TextField(
        controller: _note,
        focusNode: _focus,
        autofocus: widget.item.record.note.isEmpty,
        minLines: 3,
        maxLines: 5,
        maxLength: _maxLength,
        textCapitalization: TextCapitalization.sentences,
        style: style,
        // Every line gets the same height, so the text sits on the lines.
        strutStyle: const StrutStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: size,
          height: lineHeight,
          forceStrutHeight: true,
        ),
        decoration: InputDecoration.collapsed(
          hintText: 'Tap a subject, then write the topic',
          hintStyle: style.copyWith(
            height: lineHeight,
            color: AppColors.textSecondary,
          ),
        ).copyWith(counterText: ''), // our own counter is below
      ),
    );
  }

  Widget _buildCount() {
    return ListenableBuilder(
      listenable: _note,
      builder: (context, _) => Row(
        children: [
          if (_note.text.isNotEmpty)
            TextButton(
              onPressed: _note.clear,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.statusError,
                textStyle: AppTextStyles.titleSmall,
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
              child: const Text('Clear'),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${_note.text.length} / $_maxLength',
                style: AppTextStyles.captionRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // '+ Subject', the default subjects, then the teacher's other ones.
  // Scrolls sideways.
  Widget _buildSubjects() {
    return StreamBuilder(
      stream: _subjects,
      builder: (context, snapshot) {
        final own = snapshot.data ?? const <String>[];
        final defaults = [for (final s in _defaultSubjects) s.toLowerCase()];
        final subjects = [
          ..._defaultSubjects,
          for (final s in own)
            if (!defaults.contains(s.toLowerCase())) s,
        ];
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none, // runs to the edge of the screen
          child: ListenableBuilder(
            listenable: _note,
            builder: (context, _) => Row(
              spacing: 8,
              children: [
                _Chip(
                  'Subject',
                  icon: const Icon(Icons.add_rounded, semanticLabel: 'Add'),
                  color: AppColors.surfaceWhite,
                  onTap: () => _addSubject(subjects),
                ),
                for (final subject in subjects)
                  if (_hasSubject(subject))
                    _Chip(
                      subject,
                      icon: const Icon(
                        Icons.check_rounded,
                        semanticLabel: 'In the note',
                      ),
                      color: AppColors.brandMintSoft,
                      onTap: () => _writeSubject(subject),
                    )
                  else
                    _Chip(
                      subject,
                      color: AppColors.brandPrimaryDark,
                      textColor: AppColors.textOnPrimary,
                      onTap: () => _writeSubject(subject),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(
    this.text, {
    required this.color,
    required this.onTap,
    this.textColor = AppColors.brandPrimaryDark,
    this.icon,
  });

  final String text;
  final Color color;
  final Color textColor;
  final Icon? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor,
        iconSize: 19,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.labelLarge,
      ),
      child: Row(spacing: 5, children: [?icon, Text(text)]),
    );
  }
}

// Shows the subject ('Math' in 'Math — Algebra') in bold green.
class _NoteController extends TextEditingController {
  _NoteController(String note) : super(text: note);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final spans = <TextSpan>[];
    for (final (i, line) in text.split('\n').indexed) {
      if (i > 0) spans.add(const TextSpan(text: '\n'));
      final dash = line.indexOf(' —');
      final end = dash < 0 ? 0 : dash;
      spans.add(
        TextSpan(
          text: line.substring(0, end),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.brandPrimary,
          ),
        ),
      );
      spans.add(TextSpan(text: line.substring(end)));
    }
    return TextSpan(style: style, children: spans);
  }
}

class _RuledLines extends CustomPainter {
  const _RuledLines(this.lineHeight);

  final double lineHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.brandMintSoft
      ..strokeWidth = 1.5;
    for (var y = lineHeight; y <= size.height + 1; y += lineHeight) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_RuledLines old) => lineHeight != old.lineHeight;
}

// The rings on top of the page.
class _Rings extends StatelessWidget {
  const _Rings();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 8; i++)
          SizedBox(
            width: 12,
            height: 34,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                const Align(
                  alignment: Alignment.bottomCenter,
                  child: CircleAvatar(
                    radius: 6,
                    backgroundColor: AppColors.brandPrimary, // the hole
                  ),
                ),
                Container(
                  width: 6,
                  height: 29,
                  decoration: BoxDecoration(
                    color: AppColors.brandMint,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
