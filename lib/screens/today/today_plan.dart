// Plain logic for the Today screen: which classes happen on a day, counts,
// and date / time text. No widgets here, so it is easy to test.

import '../../services/store/schedule_store.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// 'Sun' ... 'Sat', the names saved on a student. DateTime.weekday: Mon=1, Sun=7.
const _weekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
String dayName(DateTime d) => _weekDays[d.weekday % 7];

// Every week starts on Saturday.
const satFirstDays = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

// 'Wed, 23 Dec'
String shortDate(DateTime d) =>
    '${dayName(d)}, ${d.day} ${_months[d.month - 1].substring(0, 3)}';

// 'Wed, 23 Dec · 6:00 PM'
String dayAndTime(DateTime d, String time) => '${shortDate(d)} · $time';

// '2 Dec'
String dayMonth(DateTime d) =>
    '${d.day} ${_months[d.month - 1].substring(0, 3)}';

// 'December 2026'
String monthTitle(DateTime d) => '${_months[d.month - 1]} ${d.year}';

// Minutes after midnight for '4:00 PM' or '16:00'. Null if it can't be read.
int? parseTime(String text) {
  // The time picker can put a narrow space before AM / PM.
  final clean = text.replaceAll(RegExp(r'[  ]'), ' ').trim();
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])?$',
  ).firstMatch(clean);
  if (match == null) return null;
  var hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  final amPm = match[3]?.toUpperCase();
  if (minute > 59) return null;
  if (amPm == null) {
    if (hour > 23) return null;
  } else {
    if (hour < 1 || hour > 12) return null;
    hour = hour % 12 + (amPm == 'PM' ? 12 : 0);
  }
  return hour * 60 + minute;
}

// '5:00 PM' from an hour 0-23 and a minute.
String formatTime(int hour, int minute) {
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  final amPm = hour < 12 ? 'AM' : 'PM';
  return '$h12:${minute.toString().padLeft(2, '0')} $amPm';
}

// One class on the Today list.
class TodayClass {
  const TodayClass(this.student, this.record);

  final Student student;
  final ClassRecord record; // a fresh, unsaved one if nothing happened yet

  String get time => record.time.isEmpty ? student.time : record.time;
}

// Saved classes by id, so a student's class on a day is quick to find.
Map<String, ClassRecord> recordsById(List<ClassRecord> records) => {
  for (final r in records) r.id: r,
};

// The record of [student]'s regular class on [day], saved or fresh.
ClassRecord regularRecord(
  Student student,
  DateTime day,
  Map<String, ClassRecord> records,
) =>
    records[ClassRecord.idFor(student.id, day)] ??
    ClassRecord(studentId: student.id, date: dateOnly(day));

// Classes on [day], earliest first: regular ones that were not moved away,
// plus classes moved here from another day.
List<TodayClass> classesOn(
  DateTime day,
  List<Student> students,
  Map<String, ClassRecord> records,
) {
  final byId = {for (final s in students) s.id: s};
  final list = <TodayClass>[];
  for (final student in students) {
    if (!student.daysOn(day).contains(dayName(day))) continue;
    final since = student.since; // no classes before the student joined
    if (since != null && day.isBefore(since)) continue;
    final record = regularRecord(student, day, records);
    if (record.movedTo == null) list.add(TodayClass(student, record));
  }
  for (final record in records.values) {
    final student = byId[record.studentId];
    final movedTo = record.movedTo;
    if (student == null || movedTo == null || !sameDay(movedTo, day)) continue;
    list.add(TodayClass(student, record));
  }
  list.sort((a, b) {
    final byTime = (parseTime(a.time) ?? 0).compareTo(parseTime(b.time) ?? 0);
    return byTime != 0 ? byTime : a.student.name.compareTo(b.student.name);
  });
  return list;
}

// True when [student] has a class on [day].
bool hasClassOn(
  Student student,
  DateTime day,
  List<Student> students,
  Map<String, ClassRecord> records,
) => classesOn(day, students, records).any((c) => c.student.id == student.id);

// True when a regular class today was moved to another day.
bool anyMovedAway(
  DateTime day,
  List<Student> students,
  Map<String, ClassRecord> records,
) => students.any(
  (s) =>
      s.daysOn(day).contains(dayName(day)) &&
      regularRecord(s, day, records).movedTo != null,
);

// (taught, planned) classes of [student] in the month of [month].
(int, int) monthCount(
  Student student,
  DateTime month,
  List<Student> students,
  Map<String, ClassRecord> records,
) {
  final days = DateTime(month.year, month.month + 1, 0).day;
  var planned = 0;
  for (var d = 1; d <= days; d++) {
    final day = DateTime(month.year, month.month, d);
    if (hasClassOn(student, day, students, records)) planned++;
  }
  planned = student.target ?? planned; // the teacher's monthly target wins
  final taught = records.values.where(
    (r) =>
        r.studentId == student.id &&
        r.done &&
        r.day.year == month.year &&
        r.day.month == month.month,
  );
  return (taught.length, planned);
}

// 'Sat, 4:00 PM' for the first class after [today], within two weeks.
String? nextClassText(
  DateTime today,
  List<Student> students,
  Map<String, ClassRecord> records,
) {
  for (var i = 1; i <= 14; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    final classes = classesOn(day, students, records);
    if (classes.isNotEmpty) {
      return dayAndTime(day, classes.first.time);
    }
  }
  return null;
}

// Empty cells before day 1 in a calendar whose weeks start on Saturday.
int calendarOffset(DateTime month) =>
    (DateTime(month.year, month.month, 1).weekday + 1) % 7;

// 7 days with [day] in the middle: 3 before it and 3 after it.
List<DateTime> daysAround(DateTime day) => [
  for (var i = -3; i <= 3; i++) DateTime(day.year, day.month, day.day + i),
];

// '5:30 PM' from the hour box, the minute box and AM/PM; null if not a time.
String? timeFromBoxes(String hourText, String minuteText, bool pm) {
  final hour = int.tryParse(hourText);
  final minute = int.tryParse(minuteText);
  if (hour == null || hour < 1 || hour > 12) return null;
  if (minute == null || minute > 59) return null;
  return formatTime(hour % 12 + (pm ? 12 : 0), minute);
}

// What the teacher marked on a day in the attendance calendar.
enum DayMark { none, taught, missed }

// The class of [student] that happens on [day] (a moved class counts on its
// new day), or a fresh one for that day. Null when that day's regular class
// was moved to another day: it is marked there.
ClassRecord? attendanceRecord(
  Student student,
  DateTime day,
  Map<String, ClassRecord> records,
) {
  for (final r in records.values) {
    if (r.studentId == student.id && sameDay(r.day, day)) return r;
  }
  if (records.containsKey(ClassRecord.idFor(student.id, day))) return null;
  return ClassRecord(studentId: student.id, date: dateOnly(day));
}

// True when [student] had a class on [day] and that day is over (after
// midnight). Left unmarked, such a class counts as missed.
bool classDayOver(
  Student student,
  DateTime day,
  DateTime today,
  Map<String, ClassRecord> records,
) => day.isBefore(today) && hasClassOn(student, day, [student], records);

DayMark markOn(ClassRecord? record, {bool classOver = false}) {
  if (record == null) return DayMark.none;
  if (record.done) return DayMark.taught;
  // Not set by the teacher: a class day that is over counts as missed.
  final missed = record.missed ?? classOver;
  return missed ? DayMark.missed : DayMark.none;
}

// Tapping a day: not marked → taught → missed → not marked.
ClassRecord nextMark(ClassRecord record, {bool classOver = false}) =>
    switch (markOn(record, classOver: classOver)) {
      DayMark.none => record.copyWith(done: true, missed: () => null),
      DayMark.taught => record.copyWith(done: false, missed: () => true),
      DayMark.missed => record.copyWith(done: false, missed: () => false),
    };

// The month's class notes of [student], first day first.
List<(DateTime, String)> monthNotes(
  Student student,
  DateTime month,
  Map<String, ClassRecord> records,
) {
  final notes = [
    for (final r in records.values)
      if (r.studentId == student.id &&
          r.note.isNotEmpty &&
          r.day.year == month.year &&
          r.day.month == month.month)
        (r.day, r.note),
  ];
  notes.sort((a, b) => a.$1.compareTo(b.$1));
  return notes;
}
