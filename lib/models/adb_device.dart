enum ConnectionType { usb, wifi }

enum DeviceStatus { connected, unauthorized, offline, disconnected }

class AdbDevice {
  final String serial;
  final String? model;
  final String? manufacturer;
  final String? androidVersion;
  final String? ipAddress;
  final int? port;
  final ConnectionType connectionType;
  final DeviceStatus status;

  AdbDevice({
    required this.serial,
    this.model,
    this.manufacturer,
    this.androidVersion,
    this.ipAddress,
    this.port,
    required this.connectionType,
    required this.status,
  });

  String get displayName {
    if (manufacturer != null && model != null) {
      return '$manufacturer $model';
    }
    return model ?? serial;
  }

  bool get isWiFi => connectionType == ConnectionType.wifi;

  AdbDevice copyWith({
    String? serial,
    String? model,
    String? manufacturer,
    String? androidVersion,
    String? ipAddress,
    int? port,
    ConnectionType? connectionType,
    DeviceStatus? status,
  }) {
    return AdbDevice(
      serial: serial ?? this.serial,
      model: model ?? this.model,
      manufacturer: manufacturer ?? this.manufacturer,
      androidVersion: androidVersion ?? this.androidVersion,
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
      connectionType: connectionType ?? this.connectionType,
      status: status ?? this.status,
    );
  }

  factory AdbDevice.fromAdbLine(String line) {
    // Example: 192.168.1.4:35475	device
    // Example: ZY22G9GZ9M	device
    final parts = line.split(RegExp(r'\s+'));
    final serial = parts[0];
    final statusStr = parts.length > 1 ? parts[1] : 'unknown';

    DeviceStatus status;
    switch (statusStr) {
      case 'device':
        status = DeviceStatus.connected;
        break;
      case 'unauthorized':
        status = DeviceStatus.unauthorized;
        break;
      case 'offline':
        status = DeviceStatus.offline;
        break;
      default:
        status = DeviceStatus.disconnected;
    }

    ConnectionType type = ConnectionType.usb;
    String? ip;
    int? port;

    if (serial.contains(':')) {
      type = ConnectionType.wifi;
      final serialParts = serial.split(':');
      ip = serialParts[0];
      port = int.tryParse(serialParts[1]);
    }

    return AdbDevice(
      serial: serial,
      connectionType: type,
      status: status,
      ipAddress: ip,
      port: port,
    );
  }
}
