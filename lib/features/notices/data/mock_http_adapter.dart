import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import 'mock_notice_store.dart';

class MockHttpClientAdapter implements HttpClientAdapter {
  final Duration getDelay;
  final Duration postDelay;
  final MockNoticeStore store;

  MockHttpClientAdapter({
    required this.store,
    this.getDelay = const Duration(seconds: 5),
    this.postDelay = const Duration(milliseconds: 500),
  });

  Future<Map<String, dynamic>> _loadNoticesData() async {
    final jsonString = await rootBundle.loadString('assets/mock/notices.json');
    return json.decode(jsonString) as Map<String, dynamic>;
  }

  bool _isRead(Map<String, dynamic> notice) {
    return notice['is_read'] == true ||
        store.readIds.contains(notice['id'] as String);
  }

  ResponseBody _jsonResponse(Object data, {int statusCode = 200}) {
    return ResponseBody.fromString(
      json.encode(data),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    final method = options.method.toUpperCase();

    if (method == 'GET' && path.contains('/notices')) {
      await Future.delayed(getDelay);

      final data = await _loadNoticesData();

      // Uncomment to exercise the empty-state UI.
      // data['notices'] = [];

      if (options.queryParameters['filter'] == 'unread') {
        final notices = data['notices'] as List<dynamic>;
        data['notices'] = notices
            .where((notice) => !_isRead(notice as Map<String, dynamic>))
            .toList();
      }

      final notices = data['notices'] as List<dynamic>;
      data['notices'] = notices.map((notice) {
        final noticeData = Map<String, dynamic>.from(
          notice as Map<String, dynamic>,
        );
        if (_isRead(noticeData)) {
          noticeData['is_read'] = true;
        }
        return noticeData;
      }).toList();

      return _jsonResponse(data);
    }

    if (method == 'POST' && path.contains('/read')) {
      await Future.delayed(postDelay);

      if (path.endsWith('/read-all')) {
        final data = await _loadNoticesData();
        final notices = data['notices'] as List<dynamic>;
        final updated = notices
            .where((notice) => !_isRead(notice as Map<String, dynamic>))
            .length;
        return _jsonResponse({'updated': updated});
      }

      final regex = RegExp(r'/notices/([^/]+)/read');
      final match = regex.firstMatch(path);
      if (match != null) {
        final id = match.group(1);
        final data = await _loadNoticesData();
        final notices = data['notices'] as List<dynamic>;
        if (notices.cast<Map<String, dynamic>>().any(
          (notice) => notice['id'] == id,
        )) {
          return _jsonResponse({'id': id, 'is_read': true});
        }
      }
    }

    return _jsonResponse({'error': 'Not Found'}, statusCode: 404);
  }

  @override
  void close({bool force = false}) {}
}
