import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../main.dart';

import 'dart:io';

// ─────────────────────────────────────────────────────────────
// CONFIG
// ─────────────────────────────────────────────────────────────

class ApiConfig {
  // Dynamically assign the correct local IP based on the platform
  static String get baseUrl {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:5000/api/v1'; // Android Emulator alias
    }
    // Linux Desktop, iOS Simulator, macOS, Windows
    return 'http://127.0.0.1:5000/api/v1';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  static const String tokenKey = 'auth_token';
}

// ─────────────────────────────────────────────────────────────
// PROVIDER
// ─────────────────────────────────────────────────────────────

final apiClientProvider = Provider<ApiClient>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ApiClient(prefs);
});

// ─────────────────────────────────────────────────────────────
// API CLIENT
// ─────────────────────────────────────────────────────────────

class ApiClient {
  late final Dio _dio;
  final SharedPreferences _prefs;
  final Logger _logger = Logger();

  ApiClient(this._prefs) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.addAll([
      _authInterceptor(),
      _errorInterceptor(),
      PrettyDioLogger(
        requestHeader: true,
        requestBody: true,
      ),
    ]);
  }

  // ─────────────────────────────────────────────────────────────
  // INTERCEPTORS
  // ─────────────────────────────────────────────────────────────

  InterceptorsWrapper _authInterceptor() => InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _prefs.getString(ApiConfig.tokenKey);
          print("TOKEN => $token");
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            // Only clear if explicitly logout API
            if (error.requestOptions.path.contains('/auth/logout')) {
              await _prefs.remove(ApiConfig.tokenKey);
            }
          }
          handler.next(error);
        },
      );

  InterceptorsWrapper _errorInterceptor() => InterceptorsWrapper(
        onError: (error, handler) {
          final message = _extractErrorMessage(error);
          _logger.e('API ERROR → $message');
          handler.next(error);
        },
      );

  String _extractErrorMessage(DioException error) {
    if (error.response?.data is Map) {
      return error.response?.data['message'] ?? 'Unknown error';
    }
    return error.message ?? 'Network error';
  }

  // ─────────────────────────────────────────────────────────────
  // TOKEN HANDLING
  // ─────────────────────────────────────────────────────────────

  void setToken(String token) {
    _prefs.setString(ApiConfig.tokenKey, token);
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  void clearToken() {
    _prefs.remove(ApiConfig.tokenKey);
    _dio.options.headers.remove('Authorization');
  }

  // ─────────────────────────────────────────────────────────────
  // AUTH APIs
  // ─────────────────────────────────────────────────────────────

  Future<Response> login(Map<String, dynamic> body) =>
      _dio.post('/auth/login', data: body);

  Future<Response> register(Map<String, dynamic> body) =>
      _dio.post('/auth/register', data: body);

  Future<Response> logout() => _dio.post('/auth/logout');

  Future<Response> getProfile() => _dio.get('/auth/me');

  Future<Response> updateProfile(Map<String, dynamic> body) =>
      _dio.put('/auth/profile', data: body);

  // ─────────────────────────────────────────────────────────────
  // STATIONS APIs
  // ─────────────────────────────────────────────────────────────

  Future<Response> getStations({
    double? lat,
    double? lng,
    double radius = 10,
    String? connectorType,
    double? maxPrice,
  }) {
    return _dio.get(
      '/stations',
      queryParameters: {
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        'radius': 10000,
        if (connectorType != null) 'connector_type': connectorType,
        if (maxPrice != null) 'max_price': maxPrice,
      },
    );
  }

  Future<Response> getStationById(String id) => _dio.get('/stations/$id');

  Future<Response> getHostStations() =>
      _dio.get('/stations'); // simple working version

  Future<Response> createStation(Map<String, dynamic> body) =>
      _dio.post('/stations', data: body);

  Future<Response> updateStation(String id, Map<String, dynamic> body) =>
      _dio.put('/stations/$id', data: body);

  Future<Response> deleteStation(String id) => _dio.delete('/stations/$id');

  Future<Response> updateStationAvailability(String id, bool available) =>
      _dio.put('/stations/$id', data: {
        'is_available': available,
      });

  // ─────────────────────────────────────────────────────────────
  // BOOKINGS APIs
  // ─────────────────────────────────────────────────────────────

  Future<Response> createBooking(Map<String, dynamic> body) =>
      _dio.post('/bookings', data: body);

  Future<Response> getBookingById(String id) => _dio.get('/bookings/$id');

  Future<Response> getUserBookings() => _dio.get('/bookings');

  Future<Response> getHostBookings() => _dio.get('/bookings');

  Future<Response> cancelBooking(String id) =>
      _dio.patch('/bookings/$id/cancel');

  Future<Response> confirmBooking(String id, String paymentId) =>
      _dio.patch('/bookings/$id/confirm', data: {
        'payment_id': paymentId,
      });

  Future<Response> completeBooking(String id) =>
      _dio.patch('/bookings/$id/complete');

  Future<Response> getExactLocation(String bookingId) =>
      _dio.get('/bookings/$bookingId/location');

  // ─────────────────────────────────────────────────────────────
  // PAYMENTS APIs
  // ─────────────────────────────────────────────────────────────

  Future<Response> createPaymentOrder(Map<String, dynamic> body) =>
      _dio.post('/payments/create-order', data: body);

  Future<Response> verifyPayment(Map<String, dynamic> body) =>
      _dio.post('/payments/verify', data: body);

  Future<Response> getPaymentHistory() => _dio.get('/payments/history');

  // ─────────────────────────────────────────────────────────────
  // ADMIN APIs
  // ─────────────────────────────────────────────────────────────

  Future<Response> getAdminMetrics() => _dio.get('/admin/stats');

  Future<Response> getAllUsers({int page = 1}) =>
      _dio.get('/admin/users', queryParameters: {'page': page});

  Future<Response> getAllStationsAdmin({int page = 1}) =>
      _dio.get('/admin/stations', queryParameters: {'page': page});

  Future<Response> getAllBookingsAdmin({int page = 1}) =>
      _dio.get('/admin/bookings', queryParameters: {'page': page});
}
