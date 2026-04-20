import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:learn_link/controller/usercontroller.dart';
import 'package:learn_link/core/constants/api_endpoints.dart';

class ApiService {
  // Dio instance with default timeout
  static final Dio dioService = Dio(
    BaseOptions(
      baseUrl: Endpoints.baseUrl,
      connectTimeout:
          const Duration(seconds: 15), // wait up to 15 sec to connect
      receiveTimeout:
          const Duration(seconds: 15), // wait up to 15 sec for response
      sendTimeout: const Duration(seconds: 15), // max time to send request
      headers: {
        "Accept": "application/json",
      },
    ),
  );

  // GET request
  static Future<dynamic> getData({String? endPoint}) async {
    final userController = Get.find<UserController>();

    try {
      final response = await dioService.get(
        endPoint ?? "",
        options: Options(
          headers: {
            "Authorization": "Bearer ${userController.token.value}",
          },
        ),
      );

      print("GET Status: ${response.statusCode}");
      print("GET Data: ${response.data}");

      return response.data;
    } on DioException catch (e) {
      print("GET Status: ${e.response?.statusCode}");
      print("GET Error Body: ${e.response?.data}");
      return null;
    }
  }

  // POST request
  static Future<dynamic> postData({
    required String endpoint,
    required Map<String, dynamic> data,
    String? resetToken,
    bool useResetToken = false,
  }) async {
    final userController = Get.find<UserController>();

    try {
      final response = await dioService.post(
        endpoint,
        data: data,
        options: Options(
          headers: {
            "Authorization": useResetToken
                ? "Bearer $resetToken"
                : "Bearer ${userController.token.value}",
          },
        ),
      );
      return response.data;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout) {
        Get.snackbar("Timeout Error", "Server took too long to respond.");
      }
      if (kDebugMode) print("Dio POST Error: ${e.message}");
      return e.response?.data;
    }
  }
}
