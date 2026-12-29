import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuition_manager/app_services.dart';
import 'package:tuition_manager/screens/auth_gate.dart';
import 'package:tuition_manager/screens/home_screen.dart';
import 'package:tuition_manager/services/auth/app_user.dart';

import 'fake_auth.dart';
import 'memory_store.dart';

class _Auth extends FakeAuth {
  @override
  Stream<AppUser?> authStateChanges() => Stream.value(user);
}

void main() {
  testWidgets('after log in the home page opens at once', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    authService = _Auth()
      ..user = const AppUser(id: 'u1', name: 'Rahima', email: 'r@x.com');
    scheduleStore = MemoryStore();
    await tester.pumpWidget(const MaterialApp(home: AuthGate()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Hi, Rahima'), findsOneWidget);
  });
}
