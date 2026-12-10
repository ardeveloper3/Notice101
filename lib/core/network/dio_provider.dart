import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../config/app_config.dart';

part 'dio_provider.g.dart';

@riverpod
Dio dio(Ref ref) {
  final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
  // Adapter will be overridden in main.dart or tests if needed,
  // but for this mock setup we can set it here or in the repo impl.
  return dio;
}
