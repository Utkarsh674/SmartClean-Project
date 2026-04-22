import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:provider/provider.dart';

import '../models/device_status.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  // Animations
  late AnimationController _pulseController;
  late AnimationController _connectBtnController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _connectBtnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _connectBtnController.dispose();
    super.dispose();
  }

  // ── Bluetooth Device Picker ───────────────────────────────────────────────
  Future<void> _showDevicePicker(BluetoothService btService) async {
    final hasPermission = await btService.requestPermissions();
    if (!hasPermission && mounted) {
      _showSnackBar('Bluetooth permissions required', isError: true);
      return;
    }

    List<BluetoothDevice> devices = [];
    try {
      devices = await btService.getPairedDevices();
    } catch (e) {
      if (mounted) _showSnackBar('Could not get paired devices: $e', isError: true);
      return;
    }

    if (!mounted) return;

    if (devices.isEmpty) {
      _showSnackBar(
        'No paired devices found. Pair HC-05 (PIN: 1234) in Android settings first.',
        isError: true,
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _DevicePickerSheet(
        devices: devices,
        onDeviceSelected: (device) async {
          Navigator.pop(context);
          final error = await btService.connect(device);
          if (mounted && error != null) {
            _showSnackBar('Connection failed: $error', isError: true);
          }
        },
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? AppTheme.accentRed : AppTheme.accentCyan,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.bgDark,
        body: Consumer<BluetoothService>(
          builder: (context, btService, _) {
            final isConnected = btService.isConnected;
            final isCleaning = btService.cleaningStatus == CleaningStatus.cleaning;

            return Stack(
              children: [
                // Background gradient mesh
                _buildBackground(isCleaning),

                SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 8),
                        _buildHeader(),
                        const SizedBox(height: 32),
                        _buildConnectionCard(btService),
                        const SizedBox(height: 28),
                        _buildStatusOrb(isCleaning, btService),
                        const SizedBox(height: 32),
                        _buildControlButtons(btService, isConnected, isCleaning),
                        const SizedBox(height: 28),
                        _buildStatusPanel(btService),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ── Background ────────────────────────────────────────────────────────────
  Widget _buildBackground(bool isCleaning) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 800),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.2,
          colors: isCleaning
              ? [const Color(0xFF003344), AppTheme.bgDark]
              : [const Color(0xFF0D1B2A), AppTheme.bgDark],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.accentCyan.withAlpha(20),
                border: Border.all(color: AppTheme.accentCyan.withAlpha(60), width: 1.5),
              ),
              child: const Icon(Icons.cleaning_services_rounded, color: AppTheme.accentCyan, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              'SmartClean',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontSize: 26,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.5,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Controller',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.accentCyan,
                letterSpacing: 4,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  // ── Connection Card ───────────────────────────────────────────────────────
  Widget _buildConnectionCard(BluetoothService btService) {
    final status = btService.connectionStatus;
    final isConnected = status == ConnectionStatus.connected;
    final isConnecting = status == ConnectionStatus.connecting;

    return _GlassCard(
      child: Row(
        children: [
          // Indicator dot
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isConnected
                  ? AppTheme.accentGreen
                  : isConnecting
                      ? AppTheme.accentOrange
                      : AppTheme.textSecondary.withAlpha(80),
              boxShadow: isConnected
                  ? [BoxShadow(color: AppTheme.accentGreen.withAlpha(100), blurRadius: 8, spreadRadius: 2)]
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isConnected
                      ? 'Connected'
                      : isConnecting
                          ? 'Connecting...'
                          : 'Not Connected',
                  style: TextStyle(
                    color: isConnected
                        ? AppTheme.accentGreen
                        : isConnecting
                            ? AppTheme.accentOrange
                            : AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                if (isConnected)
                  Text(
                    btService.connectedDeviceName,
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  )
                else if (!isConnecting)
                  const Text(
                    'Pair HC-05 (PIN: 1234) in Settings first',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _ActionButton(
            label: isConnected ? 'Disconnect' : isConnecting ? 'Connecting...' : 'Connect',
            icon: isConnected ? Icons.bluetooth_disabled_rounded : Icons.bluetooth_rounded,
            color: isConnected ? AppTheme.accentRed : AppTheme.accentCyan,
            isLoading: isConnecting,
            onTap: isConnecting
                ? null
                : () {
                    if (isConnected) {
                      btService.disconnect();
                    } else {
                      _showDevicePicker(btService);
                    }
                  },
          ),
        ],
      ),
    );
  }

  // ── Status Orb ────────────────────────────────────────────────────────────
  Widget _buildStatusOrb(bool isCleaning, BluetoothService btService) {
    return SizedBox(
      width: 200,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer pulsing ring (only when cleaning)
          if (isCleaning)
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, _) => Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.accentCyan.withAlpha(50),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),

          // Middle ring
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isCleaning
                    ? AppTheme.accentCyan.withAlpha(80)
                    : AppTheme.borderColor,
                width: 1.5,
              ),
            ),
          ),

          // Core circle
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: isCleaning
                    ? [AppTheme.accentCyan.withAlpha(30), AppTheme.bgCard]
                    : [AppTheme.bgCardLight, AppTheme.bgCard],
              ),
              border: Border.all(
                color: isCleaning ? AppTheme.accentCyan.withAlpha(120) : AppTheme.borderColor,
                width: 1.5,
              ),
              boxShadow: isCleaning
                  ? [BoxShadow(color: AppTheme.accentCyan.withAlpha(60), blurRadius: 30, spreadRadius: 5)]
                  : [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: Icon(
                    isCleaning ? Icons.cleaning_services_rounded : Icons.power_settings_new_rounded,
                    key: ValueKey(isCleaning),
                    size: 40,
                    color: isCleaning ? AppTheme.accentCyan : AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    isCleaning ? 'ACTIVE' : 'STANDBY',
                    key: ValueKey(isCleaning),
                    style: TextStyle(
                      color: isCleaning ? AppTheme.accentCyan : AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Control Buttons ───────────────────────────────────────────────────────
  Widget _buildControlButtons(BluetoothService btService, bool isConnected, bool isCleaning) {
    return Column(
      children: [
        // START button
        _BigControlButton(
          id: 'start_cleaning_btn',
          label: 'START CLEANING',
          icon: Icons.play_arrow_rounded,
          color: AppTheme.accentGreen,
          shadowColor: AppTheme.accentGreen,
          enabled: isConnected && !isCleaning,
          onTap: () {
            HapticFeedback.mediumImpact();
            btService.startCleaning();
          },
        ),
        const SizedBox(height: 16),
        // STOP button — always tappable (safety rule)
        _BigControlButton(
          id: 'stop_cleaning_btn',
          label: 'STOP CLEANING',
          icon: Icons.stop_rounded,
          color: AppTheme.accentRed,
          shadowColor: AppTheme.accentRed,
          enabled: isConnected,
          alwaysVisible: true, // Safety: stop button always rendered prominently
          onTap: () {
            HapticFeedback.heavyImpact();
            btService.stopCleaning();
          },
        ),
      ],
    );
  }

  // ── Status Panel ──────────────────────────────────────────────────────────
  Widget _buildStatusPanel(BluetoothService btService) {
    final status = btService.cleaningStatus;
    final raw = btService.lastRawMessage;

    Color statusColor;
    switch (status) {
      case CleaningStatus.cleaning:
        statusColor = AppTheme.accentGreen;
      case CleaningStatus.stopped:
        statusColor = AppTheme.accentRed;
      case CleaningStatus.userDetected:
      case CleaningStatus.obstacle:
        statusColor = AppTheme.accentOrange;
      default:
        statusColor = AppTheme.textSecondary;
    }

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.monitor_heart_rounded, color: AppTheme.accentCyan, size: 16),
              const SizedBox(width: 8),
              Text(
                'System Status',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.accentCyan,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      letterSpacing: 1,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Align(
              alignment: Alignment.centerLeft,
              key: ValueKey(status),
              child: Text(
                status.label,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (raw.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.bgDark,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.terminal_rounded, size: 12, color: AppTheme.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Arduino: $raw',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          // Signal info row
          const Row(
            children: [
              _InfoChip(label: 'HC-05 / HC-06', icon: Icons.bluetooth_rounded),
              SizedBox(width: 8),
              _InfoChip(label: '9600 baud', icon: Icons.speed_rounded),
              SizedBox(width: 8),
              _InfoChip(label: 'SPP', icon: Icons.cable_rounded),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Reusable Widgets ──────────────────────────────────────────────────────────

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(60),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _BigControlButton extends StatefulWidget {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final Color shadowColor;
  final bool enabled;
  final bool alwaysVisible;
  final VoidCallback onTap;

  const _BigControlButton({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.shadowColor,
    required this.enabled,
    required this.onTap,
    this.alwaysVisible = false,
  });

  @override
  State<_BigControlButton> createState() => _BigControlButtonState();
}

class _BigControlButtonState extends State<_BigControlButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.95,
      upperBound: 1.0,
      value: 1.0,
    );
    _scaleAnim = _scaleCtrl;
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  bool get _isActive => widget.enabled || widget.alwaysVisible;

  @override
  Widget build(BuildContext context) {
    final color = _isActive ? widget.color : AppTheme.disabledText;
    final bgColor = _isActive ? widget.color.withAlpha(20) : AppTheme.disabledBg;
    final borderColor = _isActive ? widget.color.withAlpha(80) : AppTheme.borderColor;

    return ScaleTransition(
      scale: _scaleAnim,
      child: GestureDetector(
        key: Key(widget.id),
        onTapDown: widget.enabled ? (_) => _scaleCtrl.reverse() : null,
        onTapUp: widget.enabled
            ? (_) {
                _scaleCtrl.forward();
                widget.onTap();
              }
            : null,
        onTapCancel: () => _scaleCtrl.forward(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          height: 72,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: _isActive
                ? [
                    BoxShadow(
                      color: widget.shadowColor.withAlpha(50),
                      blurRadius: 20,
                      spreadRadius: 0,
                      offset: const Offset(0, 6),
                    )
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: color, size: 28),
              const SizedBox(width: 12),
              Text(
                widget.label,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isLoading;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.isLoading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(80), width: 1.2),
        ),
        child: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  color: color,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _InfoChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.bgDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: AppTheme.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

// ── Device Picker Sheet ────────────────────────────────────────────────────────
class _DevicePickerSheet extends StatelessWidget {
  final List<BluetoothDevice> devices;
  final void Function(BluetoothDevice) onDeviceSelected;

  const _DevicePickerSheet({required this.devices, required this.onDeviceSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bluetooth_searching_rounded, color: AppTheme.accentCyan, size: 20),
              const SizedBox(width: 10),
              Text(
                'Select Bluetooth Device',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Select your HC-05 or HC-06 module from the list below.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 20),
          ...devices.map((device) => _DeviceTile(device: device, onTap: () => onDeviceSelected(device))),
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final BluetoothDevice device;
  final VoidCallback onTap;

  const _DeviceTile({required this.device, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isHC = (device.name ?? '').toUpperCase().contains('HC');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.bgCardLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isHC ? AppTheme.accentCyan.withAlpha(80) : AppTheme.borderColor,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.bluetooth_rounded,
              color: isHC ? AppTheme.accentCyan : AppTheme.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name ?? 'Unknown Device',
                    style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    device.address,
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (isHC)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.accentCyan.withAlpha(20),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.accentCyan.withAlpha(60)),
                ),
                child: const Text(
                  'Recommended',
                  style: TextStyle(color: AppTheme.accentCyan, fontSize: 10, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
