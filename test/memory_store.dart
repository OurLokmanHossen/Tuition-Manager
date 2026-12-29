// A ScheduleStore in memory for tests. Not a test file itself.
import 'dart:async';

import 'package:tuition_manager/services/store/schedule_store.dart';

// Keeps students and classes in memory and re-sends them after each change.
class MemoryStore implements ScheduleStore {
  var studentList = <Student>[];
  bool loadFails = false; // true: students do not load
  final records = <String, ClassRecord>{};
  var subjectList = <String>['Math', 'English'];
  final _subjectEvents = StreamController<List<String>>.broadcast();
  final _studentEvents = StreamController<List<Student>>.broadcast();
  final _classEvents = StreamController<List<ClassRecord>>.broadcast();

  @override
  Stream<List<String>> subjects(String userId) async* {
    yield subjectList;
    yield* _subjectEvents.stream;
  }

  @override
  Future<void> addSubject(String userId, String subject) async {
    subjectList = [...subjectList, subject];
    _subjectEvents.add(subjectList);
  }

  @override
  Future<void> removeSubject(String userId, String subject) async {
    subjectList = [
      for (final s in subjectList)
        if (s != subject) s,
    ];
    _subjectEvents.add(subjectList);
  }

  @override
  Stream<List<Student>> students(String userId) async* {
    if (loadFails) throw Exception('offline');
    yield studentList;
    yield* _studentEvents.stream;
  }

  @override
  Stream<List<ClassRecord>> classes(
    String userId, {
    required DateTime since,
  }) async* {
    yield records.values.toList();
    yield* _classEvents.stream;
  }

  @override
  Future<void> saveClass(String userId, ClassRecord record) async {
    records[record.id] = record;
    _classEvents.add(records.values.toList());
  }

  final added = <Map<String, dynamic>>[];

  @override
  Future<void> addStudent(String userId, Map<String, dynamic> student) async {
    if (addError != null) throw addError!;
    added.add(student);
  }

  Object? addError; // set it to make addStudent fail like a server refusal

  final updated = <String, Map<String, dynamic>>{};

  @override
  Future<void> updateStudent(
    String userId,
    String studentId,
    Map<String, dynamic> fields,
  ) async {
    updated[studentId] = fields;
  }

  @override
  Future<void> deleteStudent(String userId, String studentId) async {
    studentList = [
      for (final s in studentList)
        if (s.id != studentId) s,
    ];
    records.removeWhere((_, r) => r.studentId == studentId);
    _studentEvents.add(studentList);
    _classEvents.add(records.values.toList());
  }

  var paymentList = <Payment>[];
  final _paymentEvents = StreamController<List<Payment>>.broadcast();

  @override
  Stream<List<Payment>> payments(String userId) async* {
    yield paymentList;
    yield* _paymentEvents.stream;
  }

  @override
  Future<void> savePayment(String userId, Payment payment) async {
    paymentList = [
      for (final p in paymentList)
        if (p.id != payment.id) p,
      payment,
    ];
    _paymentEvents.add(paymentList);
  }

  @override
  Future<void> deletePayment(String userId, String paymentId) async {
    paymentList = [
      for (final p in paymentList)
        if (p.id != paymentId) p,
    ];
    _paymentEvents.add(paymentList);
  }

  @override
  Future<Map<String, List<Map<String, dynamic>>>> studentData(
    String userId,
    String studentId,
  ) async => {
    'students': [
      for (final s in studentList)
        if (s.id == studentId)
          {
            'id': s.id,
            'name': s.name,
            'days': s.days,
            'oldDays': s.oldDays,
            'time': s.time,
            'target': s.target,
            'guardianPhone': s.phone,
            'fee': s.fee,
            'since': s.since == null ? null : dayKey(s.since!),
            'createdAt': s.createdAt?.toIso8601String(),
          },
    ],
    'classes': [
      for (final r in records.values)
        if (r.studentId == studentId) {...r.toMap(), 'id': r.id},
    ],
  };

  @override
  Future<void> restoreData(
    String userId,
    Map<String, List<Map<String, dynamic>>> data,
  ) async {
    studentList = [
      ...studentList,
      for (final item in data['students'] ?? const [])
        Student.fromMap(item['id'] as String, item),
    ];
    for (final item in data['classes'] ?? const []) {
      final record = ClassRecord.fromMap(item);
      records[record.id] = record;
    }
    _studentEvents.add(studentList);
    _classEvents.add(records.values.toList());
  }
}
