import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import '../provider/tuya_device_provider.dart';
// TODO: Import file provider Anda
// import 'package:your_app/providers/tuya_provider.dart';

class DevicePairingScreen extends StatefulWidget {
  const DevicePairingScreen({Key? key}) : super(key: key);

  @override
  State<DevicePairingScreen> createState() => _DevicePairingScreenState();
}

class _DevicePairingScreenState extends State<DevicePairingScreen> {
  // Menggunakan Map karena tuya_flutter_ha_sdk biasanya mereturn data berupa Map/JSON
  List<Map<String, dynamic>> _foundDevices = [];
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) _startRadarScan();
    });
  }

  // ---------------------------------------------------------
  // FASE 1: RADAR SCAN (Mencari perangkat BLE terdekat)
  // ---------------------------------------------------------
  Future<void> _startRadarScan() async {
    // 1. Ambil AuthProvider untuk mengecek apakah SDK sudah inisialisasi
    final authProvider = Provider.of<TuyaAuthProvider>(context, listen: false);

    // 2. CEK: Jika user belum login / SDK belum siap, JANGAN SCAN!
    if (!authProvider.isLoggedIn) {
      debugPrint("⛔ Tuya SDK belum siap atau User belum login. Batal scan.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap login / inisialisasi SDK terlebih dahulu')),
      );
      return; // Hentikan fungsi di sini
    }

    setState(() {
      _isScanning = true;
      _foundDevices.clear();
    });

    try {
      final deviceProvider = Provider.of<TuyaDeviceProvider>(context, listen: false);
      await deviceProvider.scanBleDevices();
    } catch (e) {
      print("Scan Error: $e");
    }

    Future.delayed(const Duration(seconds: 30), () {
      if (mounted && _isScanning) {
        setState(() => _isScanning = false);
      }
    });
  }

  // ---------------------------------------------------------
  // FASE 2: POPUP INPUT WI-FI
  // ---------------------------------------------------------
  void _showWifiInputDialog(Map<String, dynamic> selectedDevice) {
    final TextEditingController ssidController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();
    bool isPasswordVisible = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  left: 24, right: 24, top: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Enter Wi-Fi Information',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Text('Choose Wi-Fi and enter password', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 24),
                    TextField(
                      controller: ssidController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.wifi),
                        labelText: 'Wi-Fi Name (SSID)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passwordController,
                      obscureText: !isPasswordVisible,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(isPasswordVisible ? Icons.visibility : Icons.visibility_off),
                          onPressed: () {
                            setModalState(() => isPasswordVisible = !isPasswordVisible);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.brown.shade800,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: () {
                          Navigator.pop(context); // Tutup popup
                          _startFinalPairing(
                            ssidController.text,
                            passwordController.text,
                            selectedDevice,
                          );
                        },
                        child: const Text('Next', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            }
        );
      },
    );
  }

  // ---------------------------------------------------------
  // FASE 3: PROSES PAIRING UTAMA
  // ---------------------------------------------------------
  Future<void> _startFinalPairing(String ssid, String password, Map<String, dynamic> device) async {
    setState(() => _isScanning = false); // Matikan radar

    final deviceProvider = Provider.of<TuyaDeviceProvider>(context, listen: false);
    final homeProvider = Provider.of<TuyaHomeProvider>(context, listen: false);

    // Ambil Home ID aktif dari HomeProvider
    int currentHomeId = homeProvider.currentHome?['homeId'] ?? 0;

    if (currentHomeId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Tidak ada Home yang aktif')),
      );
      return;
    }

    // Mulai proses pairing
    bool success = await deviceProvider.startComboPairing(
      uuid: device['uuid'] ?? "",
      productId: device['productId'] ?? "",
      homeId: currentHomeId,
      ssid: ssid,
      password: password,
      token: "", // Token biasanya didapat dari TuyaFlutterHaSdk.getToken(homeId)
      address: device['address'] ?? "",
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Berhasil menambahkan ${device['name'] ?? "Perangkat"}!')),
      );

      // TODO: Panggil fungsi Firebase Anda di sini jika diperlukan
      // _startStreamingAndPushToFirebase(device['devId']);

      Navigator.pop(context); // Kembali ke halaman Home
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menambahkan perangkat. Waktu habis.')),
      );
    }
  }

  // ---------------------------------------------------------
  // TAMPILAN UI
  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Dengarkan status pairing dari provider untuk menampilkan loading
    final isPairing = context.watch<TuyaDeviceProvider>().isPairing;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Add Device', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      body: isPairing
          ? _buildPairingLoading()
          : Column(
        children: [
          const SizedBox(height: 32),
          const Text(
            'Searching for nearby devices...',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Make sure the device is powered on',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 50),

          // Animasi Radar
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 200,
                height: 200,
                child: _isScanning
                    ? const CircularProgressIndicator(strokeWidth: 2, color: Colors.blue)
                    : Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade800),
                  ),
                ),
              ),
              Icon(
                Icons.radar,
                size: 80,
                color: _isScanning ? Colors.blue.withOpacity(0.5) : Colors.grey.shade800,
              ),
            ],
          ),
          const SizedBox(height: 50),

          // Daftar Alat yang Ditemukan
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: _foundDevices.length,
              itemBuilder: (context, index) {
                final device = _foundDevices[index];
                return Card(
                  color: Colors.grey.shade900,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: const CircleAvatar(
                      backgroundColor: Colors.white,
                      radius: 30,
                      child: Icon(Icons.power, color: Colors.black, size: 30),
                    ),
                    title: Text(
                      device['name'] ?? 'Smart Device',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => _showWifiInputDialog(device),
                      child: const Text('Add', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPairingLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.blue),
          SizedBox(height: 24),
          Text(
            '1 device(s) being added...',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }
}