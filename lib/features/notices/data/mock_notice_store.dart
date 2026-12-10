import 'package:shared_preferences/shared_preferences.dart';

class MockNoticeStore {
  static const String readIdsPreferenceKey = 'read_notice_ids';
  static const String unreadIdsPreferenceKey = 'unread_notice_ids';
  static const String readStatesPreferenceKey = 'notice_read_states';

  final Set<String> _readIds;
  final Set<String> _unreadIds;

  MockNoticeStore({
    Set<String> readIds = const {},
    Set<String> unreadIds = const {},
  }) : _readIds = Set<String>.from(readIds),
       _unreadIds = Set<String>.from(unreadIds);

  factory MockNoticeStore.fromPreferences(SharedPreferences prefs) {
    final readIds =
        prefs.getStringList(readIdsPreferenceKey)?.toSet() ?? <String>{};
    final unreadIds =
        prefs.getStringList(unreadIdsPreferenceKey)?.toSet() ?? <String>{};

    for (final entry
        in prefs.getStringList(readStatesPreferenceKey) ?? const <String>[]) {
      if (entry.length < 3 || entry[1] != ':') continue;
      final id = entry.substring(2);
      if (entry.startsWith('r:')) {
        unreadIds.remove(id);
        readIds.add(id);
      } else if (entry.startsWith('u:')) {
        readIds.remove(id);
        unreadIds.add(id);
      }
    }

    return MockNoticeStore(readIds: readIds, unreadIds: unreadIds);
  }

  Set<String> get readIds => Set<String>.unmodifiable(_readIds);
  Set<String> get unreadIds => Set<String>.unmodifiable(_unreadIds);

  bool isRead(String id, {required bool fallback}) {
    if (_unreadIds.contains(id)) return false;
    if (_readIds.contains(id)) return true;
    return fallback;
  }

  void replaceReadStates({
    required Set<String> readIds,
    required Set<String> unreadIds,
  }) {
    _readIds
      ..clear()
      ..addAll(readIds);
    _unreadIds
      ..clear()
      ..addAll(unreadIds);
  }
}
