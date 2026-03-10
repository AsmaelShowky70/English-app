import 'package:dio/dio.dart';
import 'package:english_app/core/constants/api_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PointsRemoteDataSource {
  final Dio _dio = Dio();

  Future<int> getBalance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      _dio.options.headers['Authorization'] = 'Bearer $token';

      final response = await _dio.get('${ApiConstants.baseUrl}/points');
      return response.data['balance'];
    } catch (e) {
      return 0;
    }
  }

  Future<int> rewardAd() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      _dio.options.headers['Authorization'] = 'Bearer $token';

      final response = await _dio.post('${ApiConstants.baseUrl}/ads/reward');
      return response.data['pointsAwarded'];
    } on DioException catch (e) {
      final message =
          e.response?.data?['message'] ?? e.message ?? 'Failed to reward ad';
      throw Exception(message);
    } catch (e) {
      throw Exception('Failed to reward ad: $e');
    }
  }
}
