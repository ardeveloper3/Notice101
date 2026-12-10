import 'package:freezed_annotation/freezed_annotation.dart';

part 'notice_failure.freezed.dart';

@freezed
sealed class NoticeFailure with _$NoticeFailure {
  const factory NoticeFailure.network() = _Network;
  const factory NoticeFailure.server() = _Server;
  const factory NoticeFailure.unknown() = _Unknown;
  const factory NoticeFailure.debug() = _Debug;
}

R foldNoticeFailure<R>(
  NoticeFailure failure, {
  required R Function() network,
  required R Function() server,
  required R Function() unknown,
  required R Function() debug,
}) {
  return switch (failure) {
    _Network() => network(),
    _Server() => server(),
    _Unknown() => unknown(),
    _Debug() => debug(),
  };
}
