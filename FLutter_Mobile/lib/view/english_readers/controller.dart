import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:learn_link/controller/usercontroller.dart';
import 'package:learn_link/core/constants/api_endpoints.dart';
import 'package:learn_link/core/services/http_service.dart';
import 'package:learn_link/view/bottom_bar/bottomnavbar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EnglishReaderController extends GetxController {
  final userController = Get.find<UserController>();
  var studentId;

  // Future<void> SubmitReport(
  //     {required BuildContext context,
  //     bool? diagnosedDyslexic,
  //     required int ageStartedReading,
  //     userAge,
  //     familyHistoryOfDyslexia}) async {
  Future<void> SubmitReport({
    required BuildContext context,
    bool? diagnosedDyslexic,
    required int ageStartedReading,
    int? userAge,
    bool? familyHistoryOfDyslexia,
  }) async {
    try {
      // Load saved scores
      final prefs = await SharedPreferences.getInstance();
      final studentId =
          (prefs.getString("studentId") ?? prefs.getString("id") ?? "").trim();
      final resolvedFamilyHistory = familyHistoryOfDyslexia ??
          prefs.getBool("familyHistoryOfDyslexia") ??
          false;

      int readNumAsInt(String key, {int fallback = 0}) {
        final value = prefs.get(key);
        if (value is num) return value.round();
        return fallback;
      }

      double readNumAsDouble(String key, {double fallback = 0.0}) {
        final value = prefs.get(key);
        if (value is num) return value.toDouble();
        return fallback;
      }

      if (studentId.isEmpty) {
        Get.snackbar("Error", "Student ID not found. Please select a student.");
        return;
      }
      var studentData = {
        "studentId": studentId,
        "age": readNumAsInt("studentAge", fallback: userAge ?? 7),
        "ageStartedReading": ageStartedReading,
        "diagnosedDyslexic": diagnosedDyslexic ?? false,
        "familyHistoryOfDyslexia": resolvedFamilyHistory,
        "parent_history_dyslexia": resolvedFamilyHistory,
        "tasks": {
          "phonemeMatching": {
            "score": readNumAsInt("phonemeMatchingScore"),
            "time": readNumAsInt("phonemeMatchingScoreTime"),
            "errors": readNumAsInt("phonemeMatchingErrors")
          },
          "letterRecognition": {
            "score": readNumAsInt("letterRecognitionScore"),
            "time": readNumAsInt("letterRecognitionTime"),
            "errors": readNumAsInt("letterRecognitionErrors")
          },
          "attention": {
            "score": readNumAsInt("attentionScore"),
            "time": readNumAsInt("attentionTime"),
            "errors": readNumAsInt("attentionErrorCounts")
          },
          "patternMemory": {
            "score": readNumAsInt("memoryPatterScore"),
            "time": readNumAsInt("memoryPatterTime"),
            "errors": readNumAsInt("memoryPatterErrors")
          },
          "letterReversal": {
            "score": readNumAsInt("letterReversalScore"),
            "time": readNumAsInt("letterReversalTime"),
            "errors": readNumAsInt("letterReversalErrorCount")
          },
          "writing": {
            "score": readNumAsInt("writingScore"),
            "time": 0,
            "errors": 0
          },
          "speaking": {
            "pronunciationAccuracy":
                readNumAsDouble("speakingPronunciationAccuracy"),
            "readingSpeedWpm": readNumAsDouble("speakingReadingSpeedWpm"),
            "timeTaken": readNumAsInt("speakingTimeTaken"),
            "totalErrors": readNumAsInt("speakingTotalErrors"),
            "wrongWords": readNumAsInt("speakingWrongWords"),
            "totalScore": readNumAsDouble("speakingTotalScore"),
            "readingFluency": readNumAsDouble("speakingReadingFluency")
          }
        }
      };

      final childStylePayload = {
        "studentId": studentId,
        "age": readNumAsInt("studentAge", fallback: userAge ?? 7),
        "diagnosedDyslexic": diagnosedDyslexic ?? false,
        "tasks": {
          "phonemeMatching": {
            "score": readNumAsInt("phonemeMatchingScore"),
            "time": readNumAsInt("phonemeMatchingScoreTime"),
            "errors": readNumAsInt("phonemeMatchingErrors")
          },
          "letterRecognition": {
            "score": readNumAsInt("letterRecognitionScore"),
            "time": readNumAsInt("letterRecognitionTime"),
            "errors": readNumAsInt("letterRecognitionErrors")
          },
          "attention": {
            "score": readNumAsInt("attentionScore"),
            "time": readNumAsInt("attentionTime"),
            "errors": readNumAsInt("attentionErrorCounts")
          },
          "patternMemory": {
            "score": readNumAsInt("memoryPatterScore"),
            "time": readNumAsInt("memoryPatterTime"),
            "errors": readNumAsInt("memoryPatterErrors")
          }
        }
      };
      debugPrint("student data ${studentData}");
      // Send to backend
      final response = await ApiService.postData(
        data: studentData,
        endpoint: Endpoints.submitEnglishResult,
      );

      if (response != null && response["success"] == true) {
        _showDiagnosisDialog(context, response["result"] ?? response["data"]);
      } else {
        debugPrint("submitEnglishResult failed response: $response");

        // Fallback: submit with child-test payload shape validated in Postman.
        final fallbackResponse = await ApiService.postData(
          data: childStylePayload,
          endpoint: Endpoints.submitKidsResult,
        );

        if (fallbackResponse != null && fallbackResponse["success"] == true) {
          debugPrint("Fallback submit-child-test succeeded: $fallbackResponse");
          _showDiagnosisDialog(
              context, fallbackResponse["result"] ?? fallbackResponse["data"]);
          return;
        }

        debugPrint(
            "submit-child-test fallback failed response: $fallbackResponse");
        Get.snackbar(
            "Error",
            fallbackResponse?["message"] ??
                response?["message"] ??
                "Failed to submit student report");
      }
    } catch (e) {
      Get.snackbar("Error", e.toString());
      print(e.toString());
    }
  }

  void _showDiagnosisDialog(BuildContext context, Map<String, dynamic> data) {
    bool diagnosed = data["diagnosedDyslexic"] ?? false;
    bool modelDiagnosis = data["diagnosedByModel"] ?? false;

    // safe access helpers
    Map<String, dynamic>? _section(String key) {
      final direct = data[key];
      if (direct is Map<String, dynamic>) return direct;
      final tasks = data["tasks"];
      if (tasks is Map<String, dynamic>) {
        final nested = tasks[key];
        if (nested is Map<String, dynamic>) return nested;
      }
      return null;
    }

    int _getScore(String sectionKey) => _section(sectionKey)?["score"] ?? 0;
    double _getTotalScore(Map? section) =>
        section?["totalScore"]?.toDouble() ?? 0.0;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          diagnosed ? "Possible Dyslexia Detected" : "No Signs of Dyslexia",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: diagnosed ? Colors.red : Colors.green,
          ),
        ),
        content: SizedBox(
          height: 240,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                diagnosed
                    ? "Our assessment indicates signs of dyslexia. This is not a final diagnosis — please consult a professional."
                    : "Based on the test, no signs of dyslexia were detected.",
                style: TextStyle(fontSize: 16, color: Colors.black87),
              ),
              SizedBox(height: 16),
              Text("Scores Summary:",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              SizedBox(height: 8),
              Text(
                "Phoneme Matching: ${_getScore("phonemeMatching")}",
                style: TextStyle(color: Colors.black),
              ),
              Text(
                "Letter Recognition: ${_getScore("letterRecognition")}",
                style: TextStyle(color: Colors.black),
              ),
              Text(
                "Attention: ${_getScore("attention")}",
                style: TextStyle(color: Colors.black),
              ),
              Text(
                "Pattern Memory: ${_getScore("patternMemory")}",
                style: TextStyle(color: Colors.black),
              ),
              Text(
                "Reading Score: ${_getTotalScore(data["reading"])}",
                style: TextStyle(color: Colors.black),
              ),
              SizedBox(height: 8),
              Text("Model Diagnosis: $modelDiagnosis",
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.to(() => GuardianNavBar()),
            child: Text("Close"),
          ),
        ],
      ),
    );
  }
}
