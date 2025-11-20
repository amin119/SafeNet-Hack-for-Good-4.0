import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/device_service.dart';

class ConnectDeviceScreen extends StatelessWidget {
  const ConnectDeviceScreen({super.key});

  Widget _deviceTile(BuildContext context, DeviceType type, String title, String subtitle) {
    final svc = context.watch<DeviceService>();
    final selectedType = svc.devices.isNotEmpty ? svc.devices.first.type : null;
    final highlight = (selectedType == type);

    return GestureDetector(
      onTap: () {
        // start scan for that type
        svc.startScan(type: type);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlight ? const Color(0xFF12202A) : const Color(0xFF111827),
          borderRadius: BorderRadius.circular(12),
          border: highlight ? Border.all(color: const Color(0xFFEF4444), width: 2) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: const Color(0xFF0F1720), borderRadius: BorderRadius.circular(10)),
              child: Center(child: Icon(type == DeviceType.camera ? Icons.videocam : Icons.watch, color: const Color(0xFFEF4444))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(subtitle, style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
              ]),
            ),
            Icon(Icons.chevron_right, color: const Color(0xFF94A0B6)),
          ],
        ),
      ),
    );
  }

  Widget _searchCard(BuildContext context) {
    final svc = context.watch<DeviceService>();
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          SizedBox(
            height: 110,
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: CircularProgressIndicator(
                      value: svc.scanning ? null : 0.0,
                      color: const Color(0xFFEF4444),
                      strokeWidth: 6,
                    ),
                  ),
                  const Icon(Icons.bluetooth, size: 36, color: Color(0xFFEF4444)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(svc.scanning ? 'Searching for Device...' : (svc.devices.isNotEmpty ? 'Devices Found' : 'Not Searching'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 8),
          Text(
            svc.scanning ? 'Make sure your device is turned on and in pairing mode.' : (svc.devices.isNotEmpty ? 'Tap Connect on a discovered device to pair.' : 'Tap a device above to start scanning.'),
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: const Color(0xFF94A0B6)),
          ),

          // discovered devices list
          if (svc.devices.isNotEmpty) ...[
            const SizedBox(height: 12),
            Column(
              children: svc.devices.map((d) {
                return ListTile(
                  tileColor: const Color(0xFF0F1726),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  title: Text(d.name, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700)),
                  subtitle: Text(d.type == DeviceType.camera ? 'In-Car Camera' : 'Smartwatch', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                  trailing: ElevatedButton(
                    onPressed: d.connected ? null : () => context.read<DeviceService>().connect(d.id),
                    style: ElevatedButton.styleFrom(backgroundColor: d.connected ? Colors.grey : const Color(0xFFEF4444)),
                    child: Text(d.connected ? 'Connected' : 'Connect'),
                  ),
                );
              }).toList(),
            )
          ]
        ],
      ),
    );
  }

  Widget _instructionItem(int n, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(radius: 12, backgroundColor: const Color(0xFFEF4444), child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 12))),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: GoogleFonts.inter(color: const Color(0xFF94A0B6)))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
  return Scaffold(
      backgroundColor: const Color(0xFF0D122B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
        centerTitle: true,
        title: Text('Connect a Device', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
          child: Column(
            children: [
              const SizedBox(height: 6),
              Text('Select a device to connect', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 8),
              Text('Choose your device to begin the pairing process and enhance your road awareness.', textAlign: TextAlign.center, style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
              const SizedBox(height: 18),

              _deviceTile(context, DeviceType.camera, 'In-Car Camera', 'Stream video to detect risks'),
              _deviceTile(context, DeviceType.smartwatch, 'Smartwatch', 'Receive haptic alerts'),

              const SizedBox(height: 12),
              _searchCard(context),

              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: Text('INSTRUCTIONS', style: GoogleFonts.inter(color: const Color(0xFF94A0B6), fontWeight: FontWeight.w700))),
              const SizedBox(height: 8),
              _instructionItem(1, 'Power on your In-Car Camera. Look for a blinking blue light indicating it\'s ready to pair.'),
              _instructionItem(2, 'Keep your phone close to the camera. The app will automatically detect it within 30 seconds.'),
              _instructionItem(3, 'Once detected, tap \"Connect\" on the prompt that appears on your screen to finalize the setup.'),

              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    // manual connect placeholder
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Scaffold(body: Center(child: Text('Manual connect flow (TODO)')))));
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text('Connect Manually', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text('Cancel', style: GoogleFonts.inter(color: const Color(0xFF94A0B6)))),
            ],
          ),
        ),
      ),
    );
  }
}
