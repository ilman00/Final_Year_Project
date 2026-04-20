import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:learn_link/controller/usercontroller.dart';
import 'package:learn_link/core/constants/api_endpoints.dart';
import 'package:learn_link/core/services/http_service.dart';
import 'package:learn_link/core/widgets/widgets.dart';

class GuardianController extends GetxController {
  RxBool isloading = false.obs;
  var gender = ''.obs;
  var isDyslexic = false.obs;
  RxBool hasParentHistory = false.obs;
  RxString selectedGender = 'Male'.obs;
  var studentData = <Map<String, dynamic>>[].obs;

  Future registerStudent({
    required String name,
    required String age,
    required String gender,
    required bool parent_history_dyslexia,
    required bool isDyslexic,
  }) async {
    Map<String, dynamic> data = {
      "name": name,
      "age": int.tryParse(age) ?? 0,
      "gender": gender,
      "parent_history_dyslexia": parent_history_dyslexia,
      "is_dyslexic": isDyslexic,
    };

    Widgets.showLoader("Registering Student");
    try {
      final response = await ApiService.postData(
        endpoint: Endpoints.registerStudent,
        data: data,
      );

      if (response["message"] == "Student created successfully") {
        Widgets.hideLoader();
        Get.snackbar(
            "Registration Completed", "Student registered successfully");
        // SAVE STUDENT DETAILS
        var newStudentId = response["student"]["_id"];
        var newStudentAge =
            int.tryParse(response["student"]["age"].toString()) ?? 7;

        await Get.find<UserController>().saveCurrentStudentDetail(
          studentId: newStudentId,
          studentAge: newStudentAge,
          familyHistoryDyslexic: parent_history_dyslexia,
        );
      } else {
        Widgets.hideLoader();
        Get.snackbar("Error", response["message"].toString());
      }
    } catch (e) {
      Widgets.hideLoader();
      debugPrint("Error registering student: $e");
    }
  }

  Future getRegisteredStudents() async {
    try {
      Widgets.showLoader("Loading Students");
      isloading.value = true;

      final response =
          await ApiService.getData(endPoint: Endpoints.getStudents);

      debugPrint("Response: $response");

      if (response == null ||
          response["students"] == null ||
          response["students"] is! List ||
          (response["students"] as List).isEmpty) {
        studentData.clear();
        debugPrint("No students found");
        return;
      }

      studentData.assignAll(
        (response["students"] as List).map((student) {
          final parentHistory = student["parent_history_dyslexia"] == true;
          return {
            "id": student["_id"],
            "_id": student["_id"],
            "name": student["name"],
            "age": int.tryParse(student["age"].toString()) ?? 0,
            "gender": student["gender"],
            "parent_history": parentHistory,
            "parent_history_dyslexia": parentHistory,
            "label": student["dyslexiaLabel"] ?? "unknown",
          };
        }).toList(),
      );
    } catch (e) {
      Get.snackbar("Error", "Get Registered Student ${e.toString()}");
    } finally {
      Widgets.hideLoader();
      isloading.value = false;
    }
  }
}
