import 'dart:math';

import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../services/store/schedule_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/page_widgets.dart';
import '../today/today_plan.dart' show recordsById;

// Small pieces shared by the Students screens (S16-S20).

// A ring that fills clockwise from the top, with [child] in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.size,
    required this.stroke,
    required this.value,
    required this.child,
  });

  final double size;
  final double stroke;
  final double value; // 0 to 1
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(stroke, value.clamp(0, 1).toDouble()),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.stroke, this.value);

  final double stroke;
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(
      rect,
      0,
      2 * pi,
      false,
      paint..color = AppColors.brandPrimarySoft,
    );
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * value,
      false,
      paint..color = AppColors.brandPrimary,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.stroke != stroke || old.value != value;
}

// Loads the teacher's students and their classes planned on [since] or later,
// and builds with both. Shows a spinner first, and "Try again" on errors.
class StudentData extends StatefulWidget {
  const StudentData({
    super.key,
    required this.userId,
    required this.since,
    required this.builder,
  });

  final String userId;
  final DateTime since;
  final Widget Function(
    BuildContext context,
    List<Student> students,
    Map<String, ClassRecord> records,
  )
  builder;

  @override
  State<StudentData> createState() => _StudentDataState();
}

class _StudentDataState extends State<StudentData> {
  // Made once (and again only for a new [since]): a new stream on every
  // rebuild would flash the spinner.
  late Stream<List<Student>> _students = _loadStudents();
  late Stream<List<ClassRecord>> _classes = _loadClasses();

  Stream<List<Student>> _loadStudents() =>
      scheduleStore.students(widget.userId);

  Stream<List<ClassRecord>> _loadClasses() =>
      scheduleStore.classes(widget.userId, since: widget.since);

  void _retry() => setState(() {
    _students = _loadStudents();
    _classes = _loadClasses();
  });

  @override
  void didUpdateWidget(StudentData old) {
    super.didUpdateWidget(old);
    if (old.since != widget.since) _classes = _loadClasses();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Student>>(
      stream: _students,
      builder: (context, students) => StreamBuilder<List<ClassRecord>>(
        stream: _classes,
        builder: (context, classes) {
          if (students.hasError || classes.hasError) {
            return LoadError(onRetry: _retry);
          }
          final studentList = students.data;
          final classList = classes.data;
          if (studentList == null || classList == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return widget.builder(context, studentList, recordsById(classList));
        },
      ),
    );
  }
}
