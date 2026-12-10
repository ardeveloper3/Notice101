// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notice_board_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(NoticeBoardController)
final noticeBoardControllerProvider = NoticeBoardControllerProvider._();

final class NoticeBoardControllerProvider
    extends $AsyncNotifierProvider<NoticeBoardController, NoticeBoardState> {
  NoticeBoardControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: _disableAutomaticRetry,
        name: r'noticeBoardControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noticeBoardControllerHash();

  @$internal
  @override
  NoticeBoardController create() => NoticeBoardController();
}

String _$noticeBoardControllerHash() =>
    r'54b3ddc26513ca98ff7cc290d5974dc28f678b90';

abstract class _$NoticeBoardController
    extends $AsyncNotifier<NoticeBoardState> {
  FutureOr<NoticeBoardState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<NoticeBoardState>, NoticeBoardState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<NoticeBoardState>, NoticeBoardState>,
              AsyncValue<NoticeBoardState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
