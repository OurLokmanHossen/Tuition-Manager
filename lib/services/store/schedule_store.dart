// Students and their classes. Screens only use ScheduleStore;
// Firebase (and a future backend) has its own version.

const freePlanStudentLimit = 3;

// A student with their schedule.
class Student {
  const Student({
    required this.id,
    required this.name,
    required this.days,
    required this.time,
    this.target,
    this.phone = '',
    this.fee,
    this.since,
    this.createdAt,
    this.oldDays = const {},
  });

  final String id;
  final String name;
  final List<String> days; // regular class days: 'Sun' ... 'Sat'
  final String time; // regular class time, like '4:00 PM'
  final int? target; // classes per month; null = count the class days
  final String phone; // guardian phone, '' if none
  final int? fee; // monthly fee in Tk
  final DateTime? since; // first day of classes; null = always had classes
  // When it was added, for the list order. Null for students added before
  // this was saved.
  final DateTime? createdAt;
  // The class days before a change: '2026-12-26' (day of the change) -> days.
  final Map<String, List<String>> oldDays;

  // The class days as they were on [day].
  List<String> daysOn(DateTime day) {
    final changes = [
      for (final date in oldDays.keys)
        if (dayKey(day).compareTo(date) < 0) date,
    ]..sort();
    return changes.isEmpty ? days : oldDays[changes.first]!;
  }

  factory Student.fromMap(String id, Map<String, dynamic> data) => Student(
    id: id,
    name: data['name'] as String? ?? '',
    days: List<String>.from(data['days'] as List? ?? const []),
    time: data['time'] as String? ?? '',
    target: (data['target'] as num?)?.toInt(),
    phone: data['guardianPhone'] as String? ?? '',
    fee: (data['fee'] as num?)?.toInt(),
    since: DateTime.tryParse(data['since'] as String? ?? ''),
    createdAt: DateTime.tryParse(data['createdAt'] as String? ?? ''),
    oldDays: {
      for (final MapEntry(:key, :value)
          in (data['oldDays'] as Map? ?? const {}).entries)
        key as String: List<String>.from(value as List),
    },
  );
}

// One class of one student. Only saved once something happens to it:
// marked taught, a note, another time, or moved to another day.
class ClassRecord {
  const ClassRecord({
    required this.studentId,
    required this.date,
    this.movedTo,
    this.done = false,
    this.missed,
    this.note = '',
    this.time = '',
  });

  final String studentId;
  final DateTime date; // the day it was planned on (regular day)
  final DateTime? movedTo; // the day it happens instead, if moved
  final bool done;
  // Set by the teacher in the attendance calendar: true = red, false = plain.
  // null = not set, so a class day that is over shows red by itself.
  final bool? missed;
  final String note;
  final String time; // only this class's time; '' = the student's usual time

  // The day the class really happens.
  DateTime get day => movedTo ?? date;

  String get id => idFor(studentId, date);

  static String idFor(String studentId, DateTime date) =>
      '${studentId}_${dayKey(date)}';

  ClassRecord copyWith({
    DateTime? Function()? movedTo,
    bool? done,
    bool? Function()? missed,
    String? note,
    String? time,
  }) => ClassRecord(
    studentId: studentId,
    date: date,
    movedTo: movedTo == null ? this.movedTo : movedTo(),
    done: done ?? this.done,
    missed: missed == null ? this.missed : missed(),
    note: note ?? this.note,
    time: time ?? this.time,
  );

  Map<String, dynamic> toMap() => {
    'studentId': studentId,
    'date': dayKey(date),
    'movedTo': movedTo == null ? null : dayKey(movedTo!),
    'done': done,
    'missed': missed,
    'note': note,
    'time': time,
  };

  factory ClassRecord.fromMap(Map<String, dynamic> data) {
    final movedTo = data['movedTo'] as String?;
    return ClassRecord(
      studentId: data['studentId'] as String? ?? '',
      date: DateTime.parse(data['date'] as String),
      movedTo: movedTo == null ? null : DateTime.parse(movedTo),
      done: data['done'] as bool? ?? false,
      missed: data['missed'] as bool?,
      note: data['note'] as String? ?? '',
      time: data['time'] as String? ?? '',
    );
  }
}

// One month's fee, marked paid. One per student per month.
class Payment {
  const Payment({
    required this.studentId,
    required this.month,
    required this.amount,
    required this.paidOn,
  });

  final String studentId;
  final String month; // monthKey, like '2026-12'
  final int amount; // Tk
  final DateTime paidOn;

  String get id => '${studentId}_$month';

  Map<String, dynamic> toMap() => {
    'studentId': studentId,
    'month': month,
    'amount': amount,
    'paidOn': dayKey(paidOn),
  };

  factory Payment.fromMap(Map<String, dynamic> data) => Payment(
    studentId: data['studentId'] as String? ?? '',
    month: data['month'] as String? ?? '',
    amount: (data['amount'] as num?)?.toInt() ?? 0,
    paidOn: DateTime.tryParse(data['paidOn'] as String? ?? '') ?? DateTime(0),
  );
}

// '2026-12'
String monthKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';

// '2026-12-23'. Dates are saved as text, so time zones never shift them.
String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

abstract class ScheduleStore {
  // What the teacher teaches, like ['Math', 'English']. Edited on Profile and in notes.
  Stream<List<String>> subjects(String userId);

  Future<void> addSubject(String userId, String subject);

  Future<void> removeSubject(String userId, String subject);

  Stream<List<Student>> students(String userId);

  // Classes planned on [since] or later.
  Stream<List<ClassRecord>> classes(String userId, {required DateTime since});

  Future<void> saveClass(String userId, ClassRecord record);

  // A new student: name, guardianPhone, fee, target, days, time, since.
  Future<void> addStudent(String userId, Map<String, dynamic> student);

  // Changes only the fields in [fields].
  Future<void> updateStudent(
    String userId,
    String studentId,
    Map<String, dynamic> fields,
  );

  // Removes the student and all their classes. Their payments stay: the
  // teacher did get that money, so the income graph keeps it.
  Future<void> deleteStudent(String userId, String studentId);

  // A copy of one student with their classes:
  // {'students': [...], 'classes': [...]}, each item the
  // saved fields plus its 'id'. Taken before a delete so Undo can put it back.
  Future<Map<String, List<Map<String, dynamic>>>> studentData(
    String userId,
    String studentId,
  );

  // Saves [data] (same shape as studentData) back with the same ids.
  // Other saved data stays as it is.
  Future<void> restoreData(
    String userId,
    Map<String, List<Map<String, dynamic>>> data,
  );

  // Every payment of every month.
  Stream<List<Payment>> payments(String userId);

  Future<void> savePayment(String userId, Payment payment);

  Future<void> deletePayment(String userId, String paymentId);
}

// The collections of a user's data, in studentData / restoreData.
const dataCollections = ['students', 'classes', 'payments'];
