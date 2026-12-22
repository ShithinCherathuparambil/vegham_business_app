import 'dart:developer' as developer;
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'connectivity_interceptor.dart';
import 'token_service.dart';

class DioModule {
  Dio createDio({required String baseUrl}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
      ),
    );

    // SSL Pinning Configuration (Optional per host)
    // Set [pinnedFingerprints] below to enforce pinning for specific hosts.
    // Until a host is added here, all valid system-trusted certificates are accepted as normal.
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.badCertificateCallback = (X509Certificate cert, String host, int port) {
          // Map of host -> expected SHA-256 fingerprint (hex, lowercase, no separators).
          // Example: {'api.yourdomain.com': 'a1b2c3...'}
          const pinnedFingerprints = <String, String>{};

          final pinnedFingerprint = pinnedFingerprints[host];
          if (pinnedFingerprint == null) {
            // No pin configured for this host: fall back to the platform's
            // normal certificate validation result (this callback only fires
            // for certs that already failed that validation).
            return false;
          }

          final actualFingerprint = sha256.convert(cert.der).toString();
          return actualFingerprint.toLowerCase() == pinnedFingerprint.toLowerCase();
        };
        return client;
      },
    );

    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          logPrint: (obj) => developer.log(obj.toString(), name: 'VEGHAM_API'),
        ),
      );
    }
    dio.interceptors.add(ConnectivityInterceptor());
    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = TokenService().accessToken;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          if (e.response?.statusCode == 401) {
            try {
              final newAccessToken = await TokenService().refreshTokenApi();
              if (newAccessToken != null) {
                // Retry request with new token
                final options = e.requestOptions;
                options.headers['Authorization'] = 'Bearer $newAccessToken';
                
                final response = await dio.fetch(options);
                return handler.resolve(response);
              }
            } catch (err) {
              return handler.next(e);
            }
          }
          return handler.next(e);
        },
      ),
    );

    return dio;
  }
}
