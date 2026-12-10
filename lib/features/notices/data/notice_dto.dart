import 'package:freezed_annotation/freezed_annotation.dart';

import '../domain/notice.dart';
import '../domain/notice_category.dart';

part 'notice_dto.freezed.dart';
part 'notice_dto.g.dart';

@freezed
abstract class NoticeDto with _$NoticeDto {
  const factory NoticeDto({
    required String id,
    required String category,
    @JsonKey(name: 'title_en') required String titleEn,
    @JsonKey(name: 'title_bn') required String titleBn,
    @JsonKey(name: 'body_en') required String bodyEn,
    @JsonKey(name: 'body_bn') required String bodyBn,
    @JsonKey(name: 'published_at') required DateTime publishedAt,
    @JsonKey(name: 'is_read') required bool isRead,
    String? link,
  }) = _NoticeDto;

  factory NoticeDto.fromJson(Map<String, dynamic> json) =>
      _$NoticeDtoFromJson(json);

  const NoticeDto._();

  Notice toDomain() {
    return Notice(
      id: id,
      category: NoticeCategory.values.firstWhere(
        (e) => e.name == category,
        orElse: () => NoticeCategory.general,
      ),
      titleEn: titleEn,
      titleBn: titleBn,
      bodyEn: bodyEn,
      bodyBn: bodyBn,
      publishedAt: publishedAt,
      isRead: isRead,
      link: link,
    );
  }
}

@freezed
abstract class NoticesResponseDto with _$NoticesResponseDto {
  const factory NoticesResponseDto({
    @JsonKey(name: 'server_time') required DateTime serverTime,
    required List<NoticeDto> notices,
  }) = _NoticesResponseDto;

  factory NoticesResponseDto.fromJson(Map<String, dynamic> json) =>
      _$NoticesResponseDtoFromJson(json);

  const NoticesResponseDto._();

  NoticesResponse toDomain() {
    return NoticesResponse(
      serverTime: serverTime,
      notices: notices.map((dto) => dto.toDomain()).toList(),
    );
  }
}
