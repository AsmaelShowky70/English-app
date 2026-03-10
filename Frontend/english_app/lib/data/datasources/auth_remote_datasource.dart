import 'package:dio/dio.dart';
import 'package:english_app/core/constants/api_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRemoteDataSource {
  final Dio _dio = Dio();

  Future<String> login(String email, String password) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final response = await _dio.post(
        '${ApiConstants.baseUrl}/auth/login',
        data: {'email': normalizedEmail, 'password': password},
      );
      final token = response.data['token'];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      return token;
    } on DioException catch (e) {
      // Extract error message from backend response
      final message = e.response?.data['message'] ?? e.message;
      throw Exception(message);
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  Future<String> register(
    String name,
    String email,
    String password,
    int level,
    int interest,
  ) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final response = await _dio.post(
        '${ApiConstants.baseUrl}/auth/register',
        data: {
          'name': name,
          'email': normalizedEmail,
          'password': password,
          'englishLevel': level,
          'interest': interest,
        },
      );
      final token = response.data['token'];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      return token;
    } on DioException catch (e) {
      // Extract error message from backend response
      final message = e.response?.data['message'] ?? e.message;
      throw Exception(message);
    } catch (e) {
      throw Exception('Registration failed: $e');
    }
  }
}
