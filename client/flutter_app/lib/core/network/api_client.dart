import 'package:dio/dio.dart';

import 'dio_client.dart';

class ApiClient {
  final Dio _dio = DioClient.instance;

  Future<Map<String, dynamic>> health() async {
    final resp = await _dio.get('/health');
    return Map<String, dynamic>.from(resp.data as Map);
  }

  Future<Map<String, dynamic>> homeDashboardStats() async {
    final Response<dynamic> resp = await _dio.get(
      '/api/v1/client/home/dashboard-stats',
      options: Options(headers: <String, dynamic>{'X-Scope': 'client'}),
    );
    return Map<String, dynamic>.from(resp.data as Map);
  }
}
