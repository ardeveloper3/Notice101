class MockNoticeStore {
  static const String readIdsPreferenceKey = 'read_notice_ids';

  final Set<String> _readIds;

  MockNoticeStore({Set<String> readIds = const {}})
    : _readIds = Set<String>.from(readIds);

  Set<String> get readIds => Set<String>.unmodifiable(_readIds);

  void replaceReadIds(Set<String> ids) {
    _readIds
      ..clear()
      ..addAll(ids);
  }
}
