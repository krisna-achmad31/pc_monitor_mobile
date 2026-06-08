import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static const apiKey = "YOUR_API_KEY_HERE";



  static Future<String> getInsight({
    required int cpu,
    required double ramPercent,
    required String topProcess,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("https://openrouter.ai/api/v1/chat/completions"),
        headers: {
          "Authorization": "Bearer $apiKey",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": "meta-llama/llama-3-8b-instruct",
          "messages": [
            {
              "role": "system",
              "content": "You are a professional system architect. Provide a brief technical analysis in English. Do not use quotes or any special characters. Max 100 characters."
            },
            {
              "role": "user",
              "content": "Analysis for: CPU $cpu%, RAM ${(ramPercent * 100).toStringAsFixed(0)}%, Heaviest Process: $topProcess."
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String rawContent = data['choices'][0]['message']['content'];

        // Membersihkan tanda petik jika AI masih "nakal" memberikan simbol tersebut
        return rawContent.replaceAll('"', '').replaceAll("'", "");
      } else {
        return "Failed to fetch AI insights.";
      }
    } catch (e) {
      return "AI Service unavailable.";
    }
  }
}