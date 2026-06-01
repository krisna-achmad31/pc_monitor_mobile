import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:mobile_monitor/provider/dashboard_provider.dart';
import 'package:mobile_monitor/provider/tuya_device_provider.dart';
import 'package:mobile_monitor/screen/device_pairing_screen.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // final authProvider = TuyaAuthProvider();
  //
  // print("🛠️ Memulai Init SDK...");
  // await authProvider.initSdk();
  // print("✅ SDK Terinisialisasi: ${authProvider.isLoggedIn}");

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => TuyaAuthProvider()),
        ChangeNotifierProvider(create: (_) => TuyaHomeProvider()),
        ChangeNotifierProvider(create: (_) => TuyaDeviceProvider()),
      ],
      child: const MobileDashboardApp(),
    ),
  );
}

class MobileDashboardApp extends StatelessWidget {
  const MobileDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sistem Monitor Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF15151E),
        textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'Roboto'),
        appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late DatabaseReference databaseRef;

  @override
  void initState() {
    super.initState();
    databaseRef = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: "https://monitoringproject-b79fc-default-rtdb.firebaseio.com",
    ).ref("pc_metrics");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Sistem Monitor Pro", style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder(
        stream: databaseRef.onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: CircularProgressIndicator());
          }

          Map<dynamic, dynamic> pcsMap = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          List<Map<String, dynamic>> pcList = [];
          pcsMap.forEach((key, value) {
            pcList.add(Map<String, dynamic>.from(value));
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pcList.length,
            itemBuilder: (context, index) {
              return Consumer<DashboardProvider>(
                builder: (context, provider, child) {
                  return _buildPcCard(pcList[index], provider);
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPcCard(Map<String, dynamic> data, DashboardProvider provider) {
    final String deviceId = data['device_id'] ?? 'Unknown PC';
    final String gpuName = data['gpu_name'] ?? 'Unknown GPU';
    final int cpuUsage = data['cpu_usage'] ?? 0;
    final int pingMs = data['ping_ms'] ?? -1;

    // --- FIX SINKRONISASI DATA DARI FIREBASE (image_845f46.png) ---
    // RAM percentage dikirim sebagai String, kita parse ke double
    final double ramPercent = (double.tryParse(data['ram_percentage']?.toString() ?? "0") ?? 0.0) / 100;

    // Disk percentage dikirim sebagai String, kita parse ke double
    final double diskPercent = (double.tryParse(data['disk_percentage']?.toString() ?? "0") ?? 0.0) / 100;

    final int lastSeenMs = data['last_seen'] ?? 0;
    final bool isOnline = data['status'] == "ONLINE";
    final String lastSeenStr = DateFormat('HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(lastSeenMs));

    // List Data (PascalCase dari PowerShell)
    List<dynamic> topProcs = data['top_processes'] ?? [];
    List<dynamic> activePorts = data['active_ports'] ?? [];
    List<dynamic> usbDevices = data['usb_devices'] ?? [];

    // LOGIKA AI
    final String insight = provider.aiInsights[deviceId] ?? "Menunggu Analisa...";
    final bool isAnalyzing = provider.isAnalyzing[deviceId] ?? false;

    if (!provider.aiInsights.containsKey(deviceId) && !isAnalyzing) {
      Future.microtask(() => provider.fetchAI(data));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: _buildGlassContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.computer, color: isOnline ? Colors.cyanAccent : Colors.grey, size: 28),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(deviceId, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(gpuName.length > 25 ? "${gpuName.substring(0, 25)}..." : gpuName, style: const TextStyle(fontSize: 11, color: Colors.purpleAccent)),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.circle, color: isOnline ? Colors.greenAccent : Colors.redAccent, size: 12),
                        const SizedBox(width: 6),
                        Text(isOnline ? "ONLINE" : "OFFLINE", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(pingMs == -1 ? "Timeout" : "${pingMs}ms", style: TextStyle(color: pingMs == -1 ? Colors.red : Colors.grey, fontSize: 12)),
                  ],
                ),
              ],
            ),
            const Divider(color: Colors.white12, height: 30, thickness: 1),

            // METRICS CPU & RAM
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCircularMetric("CPU", cpuUsage / 100, "$cpuUsage%", cpuUsage > 85 ? Colors.redAccent : const Color(0xFFC0D860)),
                _buildCircularMetric("RAM", ramPercent, "${(ramPercent * 100).toStringAsFixed(0)}%", ramPercent > 0.85 ? Colors.redAccent : const Color(0xFF82B1FF)),
              ],
            ),
            const SizedBox(height: 25),

            // DISK
            const Text("DISK USAGE (C:)", style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            LinearPercentIndicator(
              lineHeight: 8.0, percent: diskPercent.clamp(0.0, 1.0),
              backgroundColor: Colors.white12, progressColor: diskPercent > 0.9 ? Colors.redAccent : Colors.orangeAccent,
              barRadius: const Radius.circular(10), padding: EdgeInsets.zero,
              trailing: Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Text("${(diskPercent * 100).toStringAsFixed(0)}%", style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ),
            ),

            const SizedBox(height: 25),

            // LIST DATA: APPS, PORTS, USB
            _buildDataList("TOP 3 RAM APPS", topProcs, Icons.apps, (item) => item['Name'] ?? "Unknown", (item) => "${item['RamMb']} MB"),
            const SizedBox(height: 15),
            _buildDataList("NETWORK PORTS", activePorts, Icons.lan, (item) => "Port ${item['Port']}", (item) => "${item['Process']}"),
            const SizedBox(height: 15),
            _buildDataList("USB DEVICES", usbDevices, Icons.usb, (item) => item['Name'] ?? "Unknown", (item) => "${item['Status']}"),

            const SizedBox(height: 20),

            // AI INSIGHTS
            _buildAIBox(provider, deviceId, insight, isAnalyzing, data),

            const SizedBox(height: 15),
            Center(child: Text("Sync Terakhir: $lastSeenStr", style: const TextStyle(color: Colors.white30, fontSize: 10))),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildCircularMetric(String label, double percent, String value, Color color) {
    return Column(
      children: [
        CircularPercentIndicator(
          radius: 40.0, lineWidth: 8.0, percent: percent.clamp(0.0, 1.0),
          center: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          progressColor: color, backgroundColor: Colors.white12, circularStrokeCap: CircularStrokeCap.round,
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildDataList(String title, List<dynamic> items, IconData icon, String Function(dynamic) labelOp, String Function(dynamic) valOp) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: Colors.grey),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Text("Tidak ada data", style: TextStyle(color: Colors.white24, fontSize: 11)),
        ...items.take(3).map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(labelOp(item), style: const TextStyle(color: Colors.white70, fontSize: 12), overflow: TextOverflow.ellipsis)),
                Text(valOp(item), style: const TextStyle(color: Colors.orangeAccent, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildAIBox(DashboardProvider provider, String deviceId, String insight, bool isAnalyzing, Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              isAnalyzing
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent))
                  : const Icon(Icons.psychology, color: Colors.cyanAccent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isAnalyzing ? "AI sedang menganalisa..." : insight,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
          if (!isAnalyzing)
            Align(
              alignment: Alignment.bottomRight,
              child: InkWell(
                onTap: () => provider.fetchAI(data),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("Re-analyze", style: TextStyle(color: Colors.cyanAccent, fontSize: 10)),
                    SizedBox(width: 4),
                    Icon(Icons.refresh, color: Colors.cyanAccent, size: 12),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGlassContainer({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A35).withOpacity(0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Padding(padding: const EdgeInsets.all(20.0), child: child)),
      ),
    );
  }

  Widget _buildTopMetric(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}