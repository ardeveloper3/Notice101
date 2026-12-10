import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'debug_switch.g.dart';

abstract interface class DebugSwitch {
  bool get shouldFailNext;
  void triggerFailure();
  void reset();
}

@riverpod
DebugSwitch debugSwitch(Ref ref) => throw UnimplementedError();
