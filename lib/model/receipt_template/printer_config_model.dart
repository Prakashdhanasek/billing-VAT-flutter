/// Printer configuration model for thermal printer connection
class PrinterConfig {
  final String? id;
  final String name;
  final PrinterConnectionType connectionType;
  final String? address; // Bluetooth MAC address or IP address
  final int? port; // For network printers
  final PrinterPaperSize paperSize;
  final bool isDefault;
  final bool autoCut;
  final int printDensity; // 1-8, default 5
  final int feedLines; // Lines to feed after print

  const PrinterConfig({
    this.id,
    required this.name,
    required this.connectionType,
    this.address,
    this.port,
    this.paperSize = PrinterPaperSize.mm80,
    this.isDefault = false,
    this.autoCut = true,
    this.printDensity = 5,
    this.feedLines = 3,
  });

  factory PrinterConfig.fromJson(Map<String, dynamic> json) {
    return PrinterConfig(
      id: json['id'] as String?,
      name: json['name'] as String? ?? 'Unknown Printer',
      connectionType: PrinterConnectionType.fromString(
        json['connectionType'] as String?,
      ),
      address: json['address'] as String?,
      port: json['port'] as int?,
      paperSize: PrinterPaperSize.fromString(json['paperSize'] as String?),
      isDefault: json['isDefault'] as bool? ?? false,
      autoCut: json['autoCut'] as bool? ?? true,
      printDensity: json['printDensity'] as int? ?? 5,
      feedLines: json['feedLines'] as int? ?? 3,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'connectionType': connectionType.value,
      'address': address,
      'port': port,
      'paperSize': paperSize.value,
      'isDefault': isDefault,
      'autoCut': autoCut,
      'printDensity': printDensity,
      'feedLines': feedLines,
    };
  }

  PrinterConfig copyWith({
    String? id,
    String? name,
    PrinterConnectionType? connectionType,
    String? address,
    int? port,
    PrinterPaperSize? paperSize,
    bool? isDefault,
    bool? autoCut,
    int? printDensity,
    int? feedLines,
  }) {
    return PrinterConfig(
      id: id ?? this.id,
      name: name ?? this.name,
      connectionType: connectionType ?? this.connectionType,
      address: address ?? this.address,
      port: port ?? this.port,
      paperSize: paperSize ?? this.paperSize,
      isDefault: isDefault ?? this.isDefault,
      autoCut: autoCut ?? this.autoCut,
      printDensity: printDensity ?? this.printDensity,
      feedLines: feedLines ?? this.feedLines,
    );
  }
}

/// Connection type for thermal printer
enum PrinterConnectionType {
  bluetooth('bluetooth'),
  wifi('wifi'),
  usb('usb');

  final String value;
  const PrinterConnectionType(this.value);

  static PrinterConnectionType fromString(String? value) {
    switch (value) {
      case 'wifi':
        return PrinterConnectionType.wifi;
      case 'usb':
        return PrinterConnectionType.usb;
      case 'bluetooth':
      default:
        return PrinterConnectionType.bluetooth;
    }
  }

  String get displayName {
    switch (this) {
      case PrinterConnectionType.bluetooth:
        return 'Bluetooth';
      case PrinterConnectionType.wifi:
        return 'WiFi/Network';
      case PrinterConnectionType.usb:
        return 'USB';
    }
  }
}

/// Paper size for thermal printer
enum PrinterPaperSize {
  mm58('58mm', 384, 32),
  mm80('80mm', 576, 48);

  final String value;
  final int dotsWidth;
  final int charsPerLine;

  const PrinterPaperSize(this.value, this.dotsWidth, this.charsPerLine);

  static PrinterPaperSize fromString(String? value) {
    switch (value) {
      case '58mm':
        return PrinterPaperSize.mm58;
      case '80mm':
      default:
        return PrinterPaperSize.mm80;
    }
  }
}

/// Discovered printer device (during scanning)
class DiscoveredPrinter {
  final String? id;
  final String name;
  final String? address;
  final PrinterConnectionType type;
  final int? rssi; // Signal strength for Bluetooth
  final bool isPaired;

  const DiscoveredPrinter({
    this.id,
    required this.name,
    this.address,
    required this.type,
    this.rssi,
    this.isPaired = false,
  });

  @override
  String toString() {
    return 'DiscoveredPrinter(name: $name, address: $address, type: ${type.displayName})';
  }
}

/// Printer status
enum PrinterStatus {
  connected,
  disconnected,
  printing,
  error,
  paperOut,
  coverOpen,
  unknown;

  String get displayName {
    switch (this) {
      case PrinterStatus.connected:
        return 'Connected';
      case PrinterStatus.disconnected:
        return 'Disconnected';
      case PrinterStatus.printing:
        return 'Printing...';
      case PrinterStatus.error:
        return 'Error';
      case PrinterStatus.paperOut:
        return 'Paper Out';
      case PrinterStatus.coverOpen:
        return 'Cover Open';
      case PrinterStatus.unknown:
        return 'Unknown';
    }
  }

  bool get isHealthy => this == PrinterStatus.connected;
}

/// Print job result
class PrintResult {
  final bool success;
  final String? message;
  final String? errorCode;

  const PrintResult({
    required this.success,
    this.message,
    this.errorCode,
  });

  factory PrintResult.success([String? message]) {
    return PrintResult(success: true, message: message ?? 'Print successful');
  }

  factory PrintResult.error(String message, [String? errorCode]) {
    return PrintResult(
      success: false,
      message: message,
      errorCode: errorCode,
    );
  }
}
