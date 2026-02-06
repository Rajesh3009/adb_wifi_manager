import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/device_provider.dart';

class ScannerView extends ConsumerStatefulWidget {
  const ScannerView({super.key});

  @override
  ConsumerState<ScannerView> createState() => _ScannerViewState();
}

class _ScannerViewState extends ConsumerState<ScannerView> {
  List<Map<String, String>> _services = [];
  bool _isScanning = false;
  String? _connectingAddress;
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _services = [];
    });

    final results = await ref.read(deviceListProvider.notifier).scanNetwork();

    if (mounted) {
      setState(() {
        _services = results;
        // Re-initialize controllers for new services
        for (var service in results) {
          final address = service['address']!;
          _controllers.putIfAbsent(address, () => TextEditingController());
        }
        _isScanning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 500,
        height: 600,
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Network Scan',
                        style: GoogleFonts.outfit(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Discovering local ADB services',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: _isScanning ? null : _startScan,
                    icon: _isScanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _services.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search,
                            size: 48,
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _isScanning
                                ? 'Scanning network...'
                                : 'No services found',
                            style: GoogleFonts.outfit(color: Colors.white38),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _services.length,
                      itemBuilder: (context, index) {
                        final service = _services[index];
                        final isLegacy = service['type'] == '_adb._tcp';
                        final address = service['address']!;
                        final controller = _controllers[address]!;
                        final isConnecting = _connectingAddress == address;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      (isLegacy ? Colors.orange : Colors.blue)
                                          .withValues(alpha: 0.1),
                                  child: Icon(
                                    isLegacy ? Icons.history : Icons.security,
                                    color: isLegacy
                                        ? Colors.orange
                                        : Colors.blue,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  service['name'] ?? 'Unknown',
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  '$address • ${isLegacy ? "Legacy" : "Secure"}',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: Colors.white54,
                                  ),
                                ),
                              ),
                              if (!isLegacy)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    16,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: controller,
                                          enabled: !isConnecting,
                                          decoration: InputDecoration(
                                            hintText: 'Pairing Code',
                                            hintStyle: GoogleFonts.outfit(
                                              fontSize: 13,
                                              color: Colors.white24,
                                            ),
                                            isDense: true,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 10,
                                                ),
                                            filled: true,
                                            fillColor: Colors.white.withValues(
                                              alpha: 0.03,
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              borderSide: BorderSide.none,
                                            ),
                                          ),
                                          style: GoogleFonts.outfit(
                                            fontSize: 13,
                                          ),
                                          keyboardType: TextInputType.number,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _buildActionButton(
                                        onPressed: isConnecting
                                            ? null
                                            : () => _handleConnect(
                                                address,
                                                isLegacy,
                                                controller.text,
                                              ),
                                        label: 'Pair & Connect',
                                        isLoading: isConnecting,
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    16,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      _buildActionButton(
                                        onPressed: isConnecting
                                            ? null
                                            : () => _handleConnect(
                                                address,
                                                isLegacy,
                                                '',
                                              ),
                                        label: 'Connect',
                                        isLoading: isConnecting,
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Close',
                    style: GoogleFonts.outfit(color: Colors.white38),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required String label,
    bool isLoading = false,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF6C63FF).withValues(alpha: 0.15),
        foregroundColor: const Color(0xFF6C63FF),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
          ),
        ),
      ),
      child: isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF)),
              ),
            )
          : Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }

  Future<void> _handleConnect(
    String address,
    bool isLegacy,
    String code,
  ) async {
    if (!isLegacy && code.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the pairing code')),
      );
      return;
    }

    setState(() {
      _connectingAddress = address;
    });

    try {
      final notifier = ref.read(deviceListProvider.notifier);

      bool success;
      if (isLegacy) {
        success = await notifier.connectManual(address);
      } else {
        success = await notifier.pairDevice(address, code);
      }

      if (mounted) {
        if (success) {
          Navigator.pop(context);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Connected to $address')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to connect. Please check details.'),
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _connectingAddress = null;
        });
      }
    }
  }
}
