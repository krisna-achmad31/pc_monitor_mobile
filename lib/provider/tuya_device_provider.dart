import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tuya_flutter_ha_sdk/models/user_model.dart';
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';

// --------------------------------------------------------------------------
// 1. CONFIGURATION (Ganti dengan AppKey & Secret Anda dari Tuya Panel)
// --------------------------------------------------------------------------
class TuyaConfig {
  static const String androidAppKey = 'ymr5fjgj9y7fyrgfun94';
  static const String androidAppSecret = 'g7w79r9rnwvjug98r4x974crynjpntvc';
  static const String iosAppKey = 'n5tm5eyfxrn55ddmnuec';
  static const String iosAppSecret = 'fxayfdrmxhvpsajggjxkewjcy37qjae4';
}

// --------------------------------------------------------------------------
// 2. AUTH & USER PROVIDER (Login, Register, Logout, Profile)
// --------------------------------------------------------------------------
class TuyaAuthProvider extends ChangeNotifier {
  ThingSmartUserModel? currentUser;
  bool isLoggedIn = false;
  bool isLoading = false;

  /// Inisialisasi SDK di Main
  Future<void> initSdk() async {
    print('step1');
    try {
      print('step2');
      await TuyaFlutterHaSdk.tuyaSdkInit(
        androidKey: TuyaConfig.androidAppKey,
        androidSecret: TuyaConfig.androidAppSecret,
        iosKey: TuyaConfig.iosAppKey,
        iosSecret: TuyaConfig.iosAppSecret,
        isDebug: true
      );
      print('step3');
      bool check = await TuyaFlutterHaSdk.checkLogin();
      if (!check) {
        print("🔐 Melakukan Test Login...");
        await login("62", "user_test_kris", "Password123!");
      }

      isLoggedIn = await TuyaFlutterHaSdk.checkLogin();
      notifyListeners();
    } catch (e) {
      debugPrint("⛔ SDK Init Failed: $e");
    }
  }

  /// Login atau Register Otomatis menggunakan UID
  Future<bool> login(String countryCode, String uid, String password) async {
    isLoading = true;
    notifyListeners();
    try {
      final result = await TuyaFlutterHaSdk.loginWithUid(
        countryCode: countryCode,
        uid: uid,
        password: password,
      );
      isLoggedIn = true;
      await fetchProfile();
      return true;
    } catch (e) {
      debugPrint("⛔ Login Error: $e");
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchProfile() async {
    try {
      currentUser = await TuyaFlutterHaSdk.getCurrentUser();
    } catch (e) {
      currentUser = null;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    await TuyaFlutterHaSdk.userLogout();
    isLoggedIn = false;
    currentUser = null;
    notifyListeners();
  }
}

// --------------------------------------------------------------------------
// 3. HOME & ROOM PROVIDER (Create Home, List Home, Room Management)
// --------------------------------------------------------------------------
class TuyaHomeProvider extends ChangeNotifier {
  List<dynamic> homes = [];
  List<dynamic> rooms = [];
  dynamic currentHome;
  bool isLoading = false;

  /// Ambil daftar semua Home
  Future<void> fetchHomes() async {
    isLoading = true;
    notifyListeners();
    try {
      homes = await TuyaFlutterHaSdk.getHomeList();
      if (homes.isNotEmpty && currentHome == null) {
        currentHome = homes.first;
      }
    } catch (e) {
      debugPrint("⛔ Get Homes Failed: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Buat Home Baru
  Future<void> createHome(String name, String geoName, double lat, double lon) async {
    try {
      await TuyaFlutterHaSdk.createHome(
        name: name,
        geoName: geoName,
        rooms: ["Living Room", "Bedroom"], // Default rooms
        latitude: lat,
        longitude: lon,
      );
      await fetchHomes();
    } catch (e) {
      debugPrint("⛔ Create Home Failed: $e");
    }
  }

  /// Manajemen Room
  Future<void> fetchRooms(int homeId) async {
    try {
      rooms = (await TuyaFlutterHaSdk.getRoomList(homeId: homeId))!;
      notifyListeners();
    } catch (e) {
      debugPrint("⛔ Get Rooms Failed: $e");
    }
  }

  Future<void> addRoom(int homeId, String roomName) async {
    await TuyaFlutterHaSdk.addRoom(homeId: homeId, roomName: roomName);
    await fetchRooms(homeId);
  }
}

// --------------------------------------------------------------------------
// 4. DEVICE & PAIRING PROVIDER (Pairing, Control, IPC Camera)
// --------------------------------------------------------------------------
class TuyaDeviceProvider extends ChangeNotifier {
  List<dynamic> homeDevices = [];
  bool isPairing = false;

  /// Ambil Device di Home tertentu
  Future<void> fetchDevices(int homeId) async {
    try {
      homeDevices = await TuyaFlutterHaSdk.getHomeDevices(homeId: homeId);
      notifyListeners();
    } catch (e) {
      debugPrint("⛔ Get Devices Failed: $e");
    }
  }

  // =========================================================================
  // METODE PAIRING (WIFI & BLE)
  // =========================================================================

  /// Pairing Wifi (EZ Mode / AP Mode)
  Future<void> startWifiPairing(String ssid, String password, String token) async {
    isPairing = true;
    notifyListeners();
    try {
      // Mode: 'ez' atau 'ap'
      await TuyaFlutterHaSdk.startConfigWiFi(
          mode: 'ez',
          ssid: ssid,
          password: password,
          token: token
      );
    } catch (e) {
      debugPrint("⛔ WiFi Pairing Failed: $e");
    }
  }

  /// Mencari perangkat BLE di sekitar (Otomatis filter perangkat Tuya)
  Future<void> scanBleDevices() async {
    try {
      print("🔍 Mencari perangkat BLE Tuya...");
      await TuyaFlutterHaSdk.discoverDeviceInfo();
      // Hasil dari discover biasanya di-handle oleh callback SDK atau
      // perlu di-listen tergantung dokumentasi lanjutan package.
    } catch (e) {
      debugPrint("⛔ Scan BLE Failed: $e");
    }
  }

  /// Pairing perangkat BLE yang ditemukan
  Future<void> pairBleOnly({
    required String uuid,
    required String productId,
    required int homeId,
    required String address,
  }) async {
    isPairing = true;
    notifyListeners();
    try {
      await TuyaFlutterHaSdk.pairBleDevice(
        uuid: uuid,
        productId: productId,
        homeId: homeId,
        address: address,
        flag: 0x01, // 0x01 biasanya untuk standar pairing
      );
      print("✅ Pairing BLE dimulai...");
    } catch (e) {
      debugPrint("⛔ Pairing BLE Failed: $e");
    } finally {
      isPairing = false;
      notifyListeners();
    }
  }

  // =========================================================================
  // METODE KONTROL & KAMERA
  // =========================================================================

  /// Device Control (Dps: Data Points)
  /// Contoh: dps = {"1": true} untuk menyalakan lampu (bervariasi tiap device)
  Future<void> controlDevice(String devId, Map<String, dynamic> dps) async {
    try {
      await TuyaFlutterHaSdk.initDevice(devId: devId);
      await TuyaFlutterHaSdk.controlMatter(devId: devId, dps: dps);
      // Opsional: fetchDevices() ulang jika UI tidak update otomatis
    } catch (e) {
      debugPrint("⛔ Control Failed: $e");
    }
  }

  /// Mulai Stream Kamera IPC
  Future<void> startCamera(String devId) async {
    try {
      await TuyaFlutterHaSdk.startLiveStream(deviceId: devId);
    } catch (e) {
      debugPrint("⛔ Camera Stream Failed: $e");
    }
  }

  /// Hentikan Stream Kamera IPC
  Future<void> stopCamera(String devId) async {
    try {
      await TuyaFlutterHaSdk.stopLiveStream(deviceId: devId);
    } catch (e) {
      debugPrint("⛔ Stop Camera Failed: $e");
    }
  }

  // Tambahkan fungsi ini di dalam TuyaDeviceProvider
  Future<bool> startComboPairing({
    required String uuid,
    required String productId,
    required int homeId,
    required String ssid,
    required String password,
    required String token,
    required String address,
  }) async {
    isPairing = true;
    notifyListeners();
    try {
      await TuyaFlutterHaSdk.startComboPairing(
        uuid: uuid,
        productId: productId,
        homeId: homeId,
        ssid: ssid,
        password: password,
        timeout: 120,
        address: address,
        flag: 0x01,
        token: token,
        deviceType: 0, // Default device type
      );
      return true;
    } catch (e) {
      debugPrint("⛔ Combo Pairing Failed: $e");
      return false;
    } finally {
      isPairing = false;
      notifyListeners();
    }
  }
}