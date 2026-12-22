import 'package:dio/dio.dart';
import '../services/connectivity_service.dart';

class ConnectivityInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final isConnected = await ConnectivityService().checkConnection();
    if (!isConnected) {
      return handler.reject(
        DioException(
          requestOptions: options,
          error: 'No internet connection detected.',
          type: DioExceptionType.connectionError,
        ),
      );
    }
    return handler.next(options);
  }
}
