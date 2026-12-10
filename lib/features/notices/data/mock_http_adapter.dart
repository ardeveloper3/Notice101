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
    return store.isRead(
      notice['id'] as String,
      fallback: notice['is_read'] == true,
    );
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
        noticeData['is_read'] = _isRead(noticeData);
        return noticeData;
      }).toList();

      return _jsonResponse(data);
    }

    if (method == 'POST' && path.startsWith('/notices/')) {
      await Future.delayed(postDelay);

      if (path.endsWith('/read-all')) {
        final data = await _loadNoticesData();
        final notices = data['notices'] as List<dynamic>;
        final updated = notices
            .where((notice) => !_isRead(notice as Map<String, dynamic>))
            .length;
        return _jsonResponse({'updated': updated});
      }

      final regex = RegExp(r'^/notices/([^/]+)/(read|unread)$');
      final match = regex.firstMatch(path);
      if (match != null) {
        final id = match.group(1);
        final isRead = match.group(2) == 'read';
        final data = await _loadNoticesData();
        final notices = data['notices'] as List<dynamic>;
        if (notices.cast<Map<String, dynamic>>().any(
          (notice) => notice['id'] == id,
        )) {
          return _jsonResponse({'id': id, 'is_read': isRead});
        }
      }
    }

    return _jsonResponse({'error': 'Not Found'}, statusCode: 404);
  }

  @override
  void close({bool force = false}) {}
}
