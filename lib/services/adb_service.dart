import 'package:flutter/foundation.dart';
import 'package:process_run/shell.dart';
import '../models/adb_device.dart';

class AdbService {
  static const Duration _timeout = Duration(seconds: 10);

  Future<List<AdbDevice>> getDevices() async {
    try {
      final results = await Shell().run('adb devices').timeout(_timeout);
      final lines = results.first.stdout.split('\n');

      final List<AdbDevice> devices = [];
      for (var i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isNotEmpty) {
          final device = AdbDevice.fromAdbLine(line);
          devices.add(await _enrichDeviceDetails(device));
        }
      }
      return devices;
    } catch (e) {
      debugPrint('Error getting devices: $e');
      return [];
    }
  }

  Future<AdbDevice> _enrichDeviceDetails(AdbDevice device) async {
    if (device.status != DeviceStatus.connected) return device;

    try {
      final results = await Shell()
          .run('''
        adb -s ${device.serial} shell getprop ro.product.model
        adb -s ${device.serial} shell getprop ro.product.manufacturer
        adb -s ${device.serial} shell getprop ro.build.version.release
      ''')
          .timeout(_timeout);

      final model = results[0].stdout.trim();
      final manufacturer = results[1].stdout.trim();
      final version = results[2].stdout.trim();

      return device.copyWith(
        model: model,
        manufacturer: manufacturer,
        androidVersion: version,
      );
    } catch (e) {
      debugPrint('Error enriching device ${device.serial}: $e');
      return device;
    }
  }

  Future<bool> enableTcpIp(String serial, {int port = 5555}) async {
    try {
      await Shell().run('adb -s $serial tcpip $port').timeout(_timeout);
      return true;
    } catch (e) {
      debugPrint('Error enabling TCP/IP: $e');
      return false;
    }
  }

  Future<bool> connect(String address) async {
    try {
      final results = await Shell()
          .run('adb connect $address')
          .timeout(_timeout);
      return results.first.stdout.contains('connected');
    } catch (e) {
      debugPrint('Error connecting: $e');
      return false;
    }
  }

  Future<bool> pair(String address, String code) async {
    try {
      final results = await Shell()
          .run('adb pair $address $code')
          .timeout(_timeout);
      return results.first.stdout.contains('Successfully paired');
    } catch (e) {
      debugPrint('Error pairing: $e');
      return false;
    }
  }

  Future<bool> disconnect(String address) async {
    try {
      await Shell().run('adb disconnect $address').timeout(_timeout);
      return true;
    } catch (e) {
      debugPrint('Error disconnecting: $e');
      return false;
    }
  }

  Future<String?> getDeviceIp(String serial) async {
    try {
      final results = await Shell()
          .run('adb -s $serial shell ip addr show wlan0')
          .timeout(_timeout);
      final stdout = results.first.stdout;
      final match = RegExp(r'inet (\d+\.\d+\.\d+\.\d+)').firstMatch(stdout);
      return match?.group(1);
    } catch (e) {
      debugPrint('Error getting IP: $e');
      return null;
    }
  }

  Future<List<Map<String, String>>> getMdnsServices() async {
    try {
      final results = await Shell().run('adb mdns services').timeout(_timeout);
      final stdout = results.first.stdout;
      final lines = stdout.split('\n');

      final List<Map<String, String>> services = [];
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith('List of')) continue;

        // Example: adb-BL5G6DH23GB030564   _adb._tcp       192.168.1.4:5555
        final parts = trimmed.split(RegExp(r'\s+'));
        if (parts.length >= 3) {
          services.add({
            'name': parts[0],
            'type': parts[1],
            'address': parts[2],
          });
        }
      }
      return services;
    } catch (e) {
      debugPrint('Error getting mDNS services: $e');
      return [];
    }
  }
}
