import 'services/auth/auth_service.dart';
import 'services/firebase/firebase_backend.dart';
import 'services/store/app_prefs.dart';
import 'services/store/schedule_store.dart';

// The ONE place that picks the backend. Screens only see these two.
late final AuthService authService;
late final ScheduleStore scheduleStore;

Future<void> setupServices() async {
  // Own backend later: replace these lines (lib/services/api/README.md).
  authService = await FirebaseAuthService.create();
  scheduleStore = FirebaseScheduleStore();
  await loadPrefs();
}
