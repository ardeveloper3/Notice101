import '../domain/debug_switch.dart';

class DebugSwitchImpl implements DebugSwitch {
  bool _shouldFailNext = false;

  @override
  bool get shouldFailNext => _shouldFailNext;

  @override
  void triggerFailure() {
    _shouldFailNext = true;
  }

  @override
  void reset() {
    _shouldFailNext = false;
  }
}
