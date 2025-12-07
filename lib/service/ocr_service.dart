import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiOcrService {
  final Dio dio = Dio();

  GeminiOcrService() {
    // Optional: log that the service is initialized
    print(
      "GeminiOcrService initialized with API key: ${dotenv.env["OCR_KEY"]}",
    );
  }

  Future<Map<String, dynamic>> extractStudentData(File file) async {
    final apiKey = dotenv.env["OCR_KEY"];
    if (apiKey == null || apiKey.isEmpty) {
      return {"error": "OCR_KEY is missing in .env file"};
    }

    try {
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
        data: jsonEncode(body),
        options: Options(headers: {"Content-Type": "application/json"}),
      );

      if (response.statusCode != 200) {
        return {"error": "OCR API returned status ${response.statusCode}"};
      }

      // Debug: print full API response
      print("OCR API response: ${response.data}");

      final candidates = response.data["candidates"];
      if (candidates == null || candidates.isEmpty) {
        return {"error": "OCR API returned no candidates"};
      }

      final answer = candidates[0]["content"]["parts"][0]["text"] ?? "";

      // Extract JSON from text using regex
      final cleaned = _extractJson(answer);

      if (cleaned.isEmpty) {
        return {
          "error": "Failed to extract JSON from OCR response",
          "raw": answer,
        };
      }

      final parsed = jsonDecode(cleaned);

      if (parsed is Map && parsed.containsKey("student")) {
        return parsed["student"];
      }

      return {"error": "JSON does not contain student field", "raw": cleaned};
    } catch (e) {
      return {"error": "OCR request failed: $e"};
    }
  }

  // Extract JSON substring from arbitrary text
  String _extractJson(String text) {
    final jsonMatch = RegExp(r'\{(?:[^{}]|(?R))*\}').firstMatch(text);
    if (jsonMatch == null) return "";
    return jsonMatch.group(0)!;
  }

  // Detect mime type based on file extension
  String _detectMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return "image/jpeg";
    if (lower.endsWith(".png")) return "image/png";
    if (lower.endsWith(".pdf")) return "application/pdf";
    return "application/octet-stream";
  }
}
