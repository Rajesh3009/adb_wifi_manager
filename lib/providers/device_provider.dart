import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/adb_device.dart';
import '../services/adb_service.dart';

final adbServiceProvider = Provider((ref) => AdbService());

final deviceListProvider =
    StateNotifierProvider<DeviceNotifier, List<AdbDevice>>((ref) {
      final adbService = ref.watch(adbServiceProvider);
      return DeviceNotifier(adbService);
    });

class DeviceNotifier extends StateNotifier<List<AdbDevice>> {
  final AdbService _adbService;
  bool _isLoading = false;

  DeviceNotifier(this._adbService) : super([]) {
    refreshDevices();
  }

  bool get isLoading => _isLoading;

  Future<void> refreshDevices() async {
    _isLoading = true;
    state = await _adbService.getDevices();
    _isLoading = false;
  }

  Future<bool> enableWifi(String serial) async {
    final ip = await _adbService.getDeviceIp(serial);
    if (ip == null) return false;

    final success = await _adbService.enableTcpIp(serial);
    if (success) {
      await Future.delayed(const Duration(seconds: 1));
      await _adbService.connect('$ip:5555');
      await refreshDevices();
      return true;
    }
    return false;
  }

  Future<bool> connectManual(String address) async {
    final success = await _adbService.connect(address);
    if (success) {
      await refreshDevices();
    }
    return success;
  }

  Future<bool> pairDevice(String address, String code) async {
    final success = await _adbService.pair(address, code);
    if (success) {
      // After pairing, we usually need to connect
      await _adbService.connect(address);
      await refreshDevices();
    }
    return success;
  }

  Future<void> disconnectDevice(String address) async {
    await _adbService.disconnect(address);
    await refreshDevices();
  }

  Future<List<Map<String, String>>> scanNetwork() async {
    return await _adbService.getMdnsServices();
  }
}
