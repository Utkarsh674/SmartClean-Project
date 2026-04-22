import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/device_status.dart';

class BluetoothService extends ChangeNotifier {
  // ── State ─────────────────────────────────────────────────────────────────
  ConnectionStatus _connectionStatus = ConnectionStatus.disconnected;
  CleaningStatus _cleaningStatus = CleaningStatus.idle;
  BluetoothConnection? _connection;
  String _connectedDeviceName = '';
  String _lastRawMessage = '';

  StreamSubscription<Uint8List>? _inputSub;
  String _buffer = '';

  // ── Getters ───────────────────────────────────────────────────────────────
  ConnectionStatus get connectionStatus => _connectionStatus;
  CleaningStatus get cleaningStatus => _cleaningStatus;
  bool get isConnected => _connectionStatus == ConnectionStatus.connected;
  String get connectedDeviceName => _connectedDeviceName;
  String get lastRawMessage => _lastRawMessage;

  // ── Bluetooth Permissions ─────────────────────────────────────────────────
  Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.bluetooth,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.location,
    ].request();
    return statuses.values.every((s) => s.isGranted);
  }

  // ── Get Paired Devices ────────────────────────────────────────────────────
  Future<List<BluetoothDevice>> getPairedDevices() async {
    final devices = await FlutterBluetoothSerial.instance.getBondedDevices();
    return devices;
  }

  // ── Connect ───────────────────────────────────────────────────────────────
  Future<String?> connect(BluetoothDevice device) async {
    if (_connectionStatus == ConnectionStatus.connecting) return null;

    _connectionStatus = ConnectionStatus.connecting;
    _connectedDeviceName = device.name ?? device.address;
    notifyListeners();

    try {
      final conn = await BluetoothConnection.toAddress(device.address)
          .timeout(const Duration(seconds: 10));
      _connection = conn;
      _connectionStatus = ConnectionStatus.connected;
      _cleaningStatus = CleaningStatus.idle;
      notifyListeners();

      // Listen for incoming data from Arduino
      _inputSub = conn.input!.listen(
        _onDataReceived,
        onDone: _onDisconnected,
        onError: (_) => _onDisconnected(),
      );

      return null; // success
    } catch (e) {
      _connectionStatus = ConnectionStatus.disconnected;
      _connectedDeviceName = '';
      notifyListeners();
      return e.toString();
    }
  }

  // ── Disconnect ────────────────────────────────────────────────────────────
  Future<void> disconnect() async {
    await _inputSub?.cancel();
    await _connection?.close();
    _onDisconnected();
  }

  void _onDisconnected() {
    _connection = null;
    _connectionStatus = ConnectionStatus.disconnected;
    _connectedDeviceName = '';
    _cleaningStatus = CleaningStatus.idle;
    _buffer = '';
    notifyListeners();
  }

  // ── Send Commands ─────────────────────────────────────────────────────────
  Future<void> startCleaning() async {
    await _sendCommand('S');
    _cleaningStatus = CleaningStatus.cleaning;
    notifyListeners();
  }

  Future<void> stopCleaning() async {
    await _sendCommand('X');
    _cleaningStatus = CleaningStatus.stopped;
    notifyListeners();
  }

  Future<void> _sendCommand(String cmd) async {
    if (!isConnected || _connection == null) return;
    try {
      _connection!.output.add(Uint8List.fromList(cmd.codeUnits));
      await _connection!.output.allSent;
    } catch (_) {
      _onDisconnected();
    }
  }

  // ── Receive Feedback from Arduino ─────────────────────────────────────────
  void _onDataReceived(Uint8List data) {
    _buffer += String.fromCharCodes(data);
    // Process complete lines
    final lines = _buffer.split('\n');
    _buffer = lines.removeLast(); // keep incomplete tail

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      _lastRawMessage = trimmed;
      _cleaningStatus = CleaningStatusLabel.fromString(trimmed);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
