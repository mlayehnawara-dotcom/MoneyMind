import 'package:flutter_riverpod/flutter_riverpod.dart';

final sessionLockProvider = NotifierProvider<SessionLock, bool>(
  SessionLock.new,
);

class SessionLock extends Notifier<bool> {
  @override
  bool build() => false;
  void lock() => state = true;
  void unlock() => state = false;
}
