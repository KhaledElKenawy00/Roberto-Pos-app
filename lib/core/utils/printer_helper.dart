import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:image/image.dart' as img;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:permission_handler/permission_handler.dart';

class EscPos {
  static const List<int> init = [0x1B, 0x40];
  static const List<int> alignCenter = [0x1B, 0x61, 0x01];
  static const List<int> alignLeft = [0x1B, 0x61, 0x00];
  static const List<int> alignRight = [0x1B, 0x61, 0x02];
  static const List<int> boldOn = [0x1B, 0x45, 0x01];
  static const List<int> boldOff = [0x1B, 0x45, 0x00];
  static const List<int> textNormal = [0x1D, 0x21, 0x00];
  static const List<int> textLarge = [0x1D, 0x21, 0x11];
  static const List<int> lineFeed = [0x0A];
}

class PrinterHelper {
  // Singleton
  static final PrinterHelper _instance = PrinterHelper._internal();
  factory PrinterHelper() => _instance;
  PrinterHelper._internal();

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  Future<bool> checkPermission() async {
    // Request Bluetooth and Location permissions
    // Android 12+ needs BLUETOOTH_SCAN, BLUETOOTH_CONNECT
    // Older Android needs BLUETOOTH, BLUETOOTH_ADMIN, ACCESS_FINE_LOCATION

    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    return statuses.values.every((status) => status.isGranted);
  }

  Future<List<BluetoothInfo>> getBondedDevices() async {
    try {
      final List<BluetoothInfo> list =
          await PrintBluetoothThermal.pairedBluetooths;
      return list;
    } catch (e) {
      return [];
    }
  }

  Future<bool> connect(String macAddress) async {
    try {
      final bool result =
          await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
      _isConnected = result;
      return result;
    } catch (e) {
      _isConnected = false;
      return false;
    }
  }

  Future<bool> disconnect() async {
    try {
      final bool result = await PrintBluetoothThermal.disconnect;
      _isConnected =
          !result; // If disconnected successfully, isConnected is false
      return result;
    } catch (e) {
      return false;
    }
  }

  Future<void> printText(String text) async {
    if (!_isConnected) return;

    // Simple text printing
    // We can use bytes for advanced formatting
    // But plugin supports basic text or bytes

    // Checking battery or connection status
    final bool connectionStatus = await PrintBluetoothThermal.connectionStatus;
    if (connectionStatus) {
      // Plugin allows sending bytes. We need ESC/POS commands for text.
      // However, the plugin might have helper.
      // Looking at doc, `writeBytes` or `writeString`?
      // The plugin `print_bluetooth_thermal` mainly exposes `writeBytes`.
      // We need a generator. `esc_pos_utils` is common but not requested.
      // But wait, `print_bluetooth_thermal` example often uses `capability_profile` and `generator`.
      // I don't have `esc_pos_utils` or similar in my pubspec.
      // The user requested `print_bluetooth_thermal`.
      // Let's assume we can send raw string bytes or use a simple helper.
      // Actually without `esc_pos_utils`, formatting is hard.
      // I will try to use `esc_pos_utils_plus` or similar if I can add it, but user gave specific packages.
      // Wait, user allowed "use required plugins".
      // "suggest barcode scanner ... and use required plugins".
      // So I can add `esc_pos_utils_plus`.

      // For now, I'll assume simple text printing by converting string to bytes.
      // ASCII bytes.
      List<int> bytes = text.codeUnits;
      await PrintBluetoothThermal.writeBytes(bytes);
    }
  }

  Future<void> printReceipt({
    required String shopName,
    required String address1,
    required String address2,
    required String phone,
    required String logoAssetPath,
    required List<Map<String, dynamic>> items, // Name, Qty, Price, Total
    required double total,
    required double shippingCost,
    required double grandTotal,
    required String deliveryMethod,
    required String customerName,
    required String customerAddress,
    required String customerPhone1,
    required String customerPhone2,
    required String footer,
    List<String> copyLabels = const ['نسخة العميل', 'نسخة المحل'],
  }) async {
    if (!_isConnected) return;

    List<int> bytes = [];

    for (var index = 0; index < copyLabels.length; index++) {
      bytes += await _buildReceiptBytes(
        shopName: shopName,
        address1: address1,
        address2: address2,
        phone: phone,
        logoAssetPath: logoAssetPath,
        items: items,
        total: total,
        shippingCost: shippingCost,
        grandTotal: grandTotal,
        deliveryMethod: deliveryMethod,
        customerName: customerName,
        customerAddress: customerAddress,
        customerPhone1: customerPhone1,
        customerPhone2: customerPhone2,
        footer: footer,
        copyLabel: copyLabels[index],
      );

      if (index != copyLabels.length - 1) {
        bytes += EscPos.lineFeed;
        bytes += EscPos.lineFeed;
        bytes += EscPos.lineFeed;
      }
    }

    await PrintBluetoothThermal.writeBytes(bytes);
  }

  Future<List<int>> _buildReceiptBytes({
    required String shopName,
    required String address1,
    required String address2,
    required String phone,
    required String logoAssetPath,
    required List<Map<String, dynamic>> items,
    required double total,
    required double shippingCost,
    required double grandTotal,
    required String deliveryMethod,
    required String customerName,
    required String customerAddress,
    required String customerPhone1,
    required String customerPhone2,
    required String footer,
    required String copyLabel,
  }) async {
    List<int> bytes = [];

    // Init
    bytes += EscPos.init;

    // Logo first
    bytes += await _buildLogoBytes(logoAssetPath);
    bytes += EscPos.lineFeed;

    // Shop Name (Center, Bold, Large)
    bytes += EscPos.alignCenter;
    bytes += EscPos.boldOn;
    bytes += EscPos.textLarge;
    bytes += _textToBytes(shopName);
    bytes += EscPos.lineFeed;

    bytes += EscPos.textNormal;

    // Address & Phone (Normal, Center)
    bytes += EscPos.textNormal;
    if (address1.isNotEmpty) {
      bytes += _textToBytes(address1);
      bytes += EscPos.lineFeed;
    }
    if (address2.isNotEmpty) {
      bytes += _textToBytes(address2);
      bytes += EscPos.lineFeed;
    }
    bytes += _textToBytes(phone);
    bytes += EscPos.lineFeed;
    bytes += EscPos.boldOff;
    bytes += _textToBytes(copyLabel);
    bytes += EscPos.lineFeed;

    if (deliveryMethod != 'pickup') {
      bytes += _textToBytes('Delivery: $deliveryMethod');
      bytes += EscPos.lineFeed;
      if (customerName.isNotEmpty) {
        bytes += _textToBytes('Customer: $customerName');
        bytes += EscPos.lineFeed;
      }
      if (customerAddress.isNotEmpty) {
        bytes += _textToBytes('Address: $customerAddress');
        bytes += EscPos.lineFeed;
      }
      if (customerPhone1.isNotEmpty) {
        bytes += _textToBytes('Phone 1: $customerPhone1');
        bytes += EscPos.lineFeed;
      }
      if (customerPhone2.isNotEmpty) {
        bytes += _textToBytes('Phone 2: $customerPhone2');
        bytes += EscPos.lineFeed;
      }
      bytes += _textToBytes('Shipping: $shippingCost');
      bytes += EscPos.lineFeed;
    }

    // Date and Time
    String formattedDate =
        DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.now());
    bytes += _textToBytes(formattedDate);
    bytes += EscPos.lineFeed;

    bytes += _textToBytes('--------------------------------');
    bytes += EscPos.lineFeed;

    // Header (Align Left)
    bytes += EscPos.alignLeft;
    bytes += _textToBytes('Item            Price   Total');
    bytes += EscPos.lineFeed;
    bytes += _textToBytes('--------------------------------');
    bytes += EscPos.lineFeed;

    // Items
    for (var item in items) {
      String name = item['name'].toString();
      String qty = item['qty'].toString();
      String price = item['price'].toString();
      String totalItem = item['total'].toString();

      String prefix = '${qty}x $name';
      if (prefix.length > 16) prefix = prefix.substring(0, 16);

      String line = prefix.padRight(16) + price.padRight(8) + totalItem;
      bytes += _textToBytes(line);
      bytes += EscPos.lineFeed;
    }

    bytes += _textToBytes('--------------------------------');
    bytes += EscPos.lineFeed;

    // Total (Align Right)
    bytes += EscPos.alignRight;
    bytes += EscPos.boldOn;
    bytes += _textToBytes('TOTAL: $total');
    bytes += EscPos.lineFeed;
    if (shippingCost > 0) {
      bytes += EscPos.boldOff;
      bytes += _textToBytes('Shipping: $shippingCost');
      bytes += EscPos.lineFeed;
      bytes += EscPos.boldOn;
      bytes += _textToBytes('GRAND TOTAL: $grandTotal');
      bytes += EscPos.lineFeed;
    }
    bytes += EscPos.boldOff;
    bytes += EscPos.lineFeed;

    // Footer (Center)
    bytes += EscPos.alignCenter;
    bytes += _textToBytes(footer);
    bytes += EscPos.lineFeed;
    bytes += EscPos.lineFeed; // One line space after footer
    bytes += EscPos.lineFeed;
    bytes += EscPos.lineFeed; // Additional Feed

    return bytes;
  }

  Future<List<int>> _buildLogoBytes(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final decoded = img.decodeImage(data.buffer.asUint8List());
      if (decoded == null) return [];

      final targetWidth = decoded.width > 384 ? 384 : decoded.width;
      final resized = img.copyResize(decoded, width: targetWidth);

      final width = resized.width;
      final height = resized.height;
      final widthBytes = (width + 7) ~/ 8;

      final bytes = <int>[];
      bytes.addAll([0x1D, 0x76, 0x30, 0x00]);
      bytes.add(widthBytes & 0xFF);
      bytes.add((widthBytes >> 8) & 0xFF);
      bytes.add(height & 0xFF);
      bytes.add((height >> 8) & 0xFF);

      for (int y = 0; y < height; y++) {
        for (int xByte = 0; xByte < widthBytes; xByte++) {
          int value = 0;
          for (int bit = 0; bit < 8; bit++) {
            final x = xByte * 8 + bit;
            if (x < width) {
              final pixel = resized.getPixel(x, y);
              final red = pixel.r.toInt();
              final green = pixel.g.toInt();
              final blue = pixel.b.toInt();
              final luminance =
                  (0.299 * red + 0.587 * green + 0.114 * blue).round();
              if (luminance < 128) {
                value |= (0x80 >> bit);
              }
            }
          }
          bytes.add(value);
        }
      }

      return bytes;
    } catch (_) {
      return [];
    }
  }

  List<int> _textToBytes(String text) {
    return utf8.encode(text);
  }
}
