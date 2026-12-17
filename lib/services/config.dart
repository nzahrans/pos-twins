import 'package:dio/dio.dart';
import '../env.dart';

Dio getDio() {
  Dio dio = Dio();

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
      options.baseUrl = Env.baseUrl;
      options.connectTimeout = const Duration(seconds: 30);
      options.receiveTimeout = const Duration(seconds: 30);

      print("--> Request: ${options.method} ${options.baseUrl}${options.path}");
      if (options.data != null) {
        print("Body: ${options.data}");
      }
      return handler.next(options);
    },
    onResponse: (Response response, ResponseInterceptorHandler handler) {
      print("<-- Response: ${response.statusCode} from ${response.requestOptions.path}");
      print("Data: ${response.data}");
      return handler.next(response);
    },
    onError: (DioException error, ErrorInterceptorHandler handler) {
      // 404 bisnis (mis. barcode belum ada) bukan gagal jaringan
      final code = error.response?.statusCode;
      if (code == 404) {
        print("<-- 404 from ${error.requestOptions.path}: ${error.response?.data}");
      } else {
        print("[!] Network Error: ${error.message} on path ${error.requestOptions.path}");
        if (error.response != null) {
          print("Response data: ${error.response?.data}");
        }
      }
      return handler.next(error);
    },
  ));

  return dio;
}
