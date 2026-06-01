class PCMetric {
  final String id;
  final String deviceId;
  final String gpuName;
  final int cpuUsage;
  final int ramUsedMb;
  final int ramTotalMb;
  final double ramPercent;
  final int diskUsedGb;
  final int diskTotalGb;
  final double diskPercent;
  final int pingMs;
  final int lastSeen;
  final List<dynamic> topProcesses;

  PCMetric({
    required this.id,
    required this.deviceId,
    required this.gpuName,
    required this.cpuUsage,
    required this.ramUsedMb,
    required this.ramTotalMb,
    required this.ramPercent,
    required this.diskUsedGb,
    required this.diskTotalGb,
    required this.diskPercent,
    required this.pingMs,
    required this.lastSeen,
    required this.topProcesses,
  });

  factory PCMetric.fromMap(String id, Map<dynamic, dynamic> map) {
    return PCMetric(
      id: id,
      deviceId: map['device_id'] ?? 'Unknown',
      gpuName: map['gpu_name'] ?? 'Unknown',
      cpuUsage: map['cpu_usage'] ?? 0,
      ramUsedMb: map['ram_used_mb'] ?? 0,
      ramTotalMb: map['ram_total_mb'] ?? 1,
      ramPercent: (map['ram_used_mb'] ?? 0) / (map['ram_total_mb'] ?? 1),
      diskUsedGb: map['disk_used_gb'] ?? 0,
      diskTotalGb: map['disk_total_gb'] ?? 1,
      diskPercent: (map['disk_used_gb'] ?? 0) / (map['disk_total_gb'] ?? 1),
      pingMs: map['ping_ms'] ?? -1,
      lastSeen: map['last_seen'] ?? 0,
      topProcesses: map['top_processes'] ?? [],
    );
  }
}