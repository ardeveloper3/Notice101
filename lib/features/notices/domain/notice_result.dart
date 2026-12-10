import 'package:freezed_annotation/freezed_annotation.dart';

import 'notice_failure.dart';

part 'notice_result.freezed.dart';

@freezed
sealed class NoticeResult<T> with _$NoticeResult<T> {
  const factory NoticeResult.success(T data) = _Success<T>;
  const factory NoticeResult.failure(NoticeFailure failure) = _Failure<T>;
}

R foldNoticeResult<T, R>(
  NoticeResult<T> result, {
  required R Function(T data) success,
  required R Function(NoticeFailure failure) failure,
}) {
  return switch (result) {
    _Success<T>(data: final data) => success(data),
    _Failure<T>(failure: final error) => failure(error),
  };
}
