import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiOcrService {
  final Dio dio = Dio();

  Future<Map<String, dynamic>> extractStudentData(File file) async {
    final apiKey = dotenv.env["OCR_KEY"];

    final bytes = await file.readAsBytes();
    final base64File = base64Encode(bytes);

    final mimeType = _detectMimeType(file.path);

    final body = {
      "contents": [
        {
          "parts": [
            {
              "inline_data": {"mime_type": mimeType, "data": base64File},
            },
            {
              "text": """
                  Extract the following student information from this document or image:

                  - Name
                  - Student Number
                  - Course
                  - Email
                  - Address
                  - Contact Number
                  - Guardian Name
                  - Guardian Contact Number

                  Return response ONLY as valid JSON exactly in this format:
                  {
                    "student": {
                      "name": "...",
                      "student_number": "...",
                      "course": "...",
                      "email": "...",
                      "address": "...",
                      "contact_number": "...",
                      "guardian_name": "...",
                      "guardian_contact": "..."
                    }
                  }
                  """,
            },
          ],
        },
      ],
    };

    final response = await dio.post(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$apiKey",
      data: body,
      options: Options(headers: {"Content-Type": "application/json"}),
    );

    final answer =
        response.data["candidates"][0]["content"]["parts"][0]["text"];

    final cleaned =
        answer
            .replaceAll(RegExp(r"^```json", multiLine: true), "")
            .replaceAll(RegExp(r"```$", multiLine: true), "")
            .trim();

    try {
      final parsed = jsonDecode(cleaned);

      if (parsed is Map && parsed.containsKey("student")) {
        return parsed["student"];
      }

      return {"error": "JSON does not contain student field", "raw": cleaned};
    } catch (e) {
      return {"error": "Failed to parse JSON", "raw": cleaned};
    }
  }

  String _detectMimeType(String path) {
    if (path.endsWith(".jpg") || path.endsWith(".jpeg")) return "image/jpeg";
    if (path.endsWith(".png")) return "image/png";
    if (path.endsWith(".pdf")) return "application/pdf";
    return "application/octet-stream";
  }
}
