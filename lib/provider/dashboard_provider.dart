import 'package:flutter/cupertino.dart';

import '../service/ai_service.dart';

class DashboardProvider extends ChangeNotifier {
  final Map<String, String> _aiInsights = {};
  final Map<String, bool> _isAnalyzing = {};

  Map<String, String> get aiInsights => _aiInsights;
  Map<String, bool> get isAnalyzing => _isAnalyzing;

  Future<void> fetchAI(Map<String, dynamic> data) async {
    final deviceId = data['device_id'] ?? "unknown";

    if (_isAnalyzing[deviceId] == true) return;

    _isAnalyzing[deviceId] = true;
    notifyListeners();

    // SINKRONISASI DATA SESUAI FIREBASE (image_845f46.png)
    final cpu = data['cpu_usage'] ?? 0;

    // Parsing ram_percentage dari String "87.72" ke double 0.8772
    final ramPercentStr = data['ram_percentage'] ?? "0";
    final ramPercent = (double.tryParse(ramPercentStr) ?? 0.0) / 100;

    // Gunakan kunci 'Name' (PascalCase) sesuai data Windows Agent
    final topProcs = data['top_processes'] ?? [];
    final topProcess = topProcs.isNotEmpty ? (topProcs[0]['Name'] ?? "Unknown") : "Unknown";

    final result = await AIService.getInsight(
      cpu: cpu,
      ramPercent: ramPercent,
      topProcess: topProcess,
    );

    _aiInsights[deviceId] = result;
    _isAnalyzing[deviceId] = false;
    notifyListeners();
  }
}