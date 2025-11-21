import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/device_service.dart';
import '../services/localization.dart';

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
          color: highlight ? Theme.of(context).cardColor.withAlpha(230) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: highlight ? Border.all(color: Theme.of(context).primaryColor, width: 2) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: Theme.of(context).cardColor.withAlpha(77), borderRadius: BorderRadius.circular(10)),
              child: Center(child: Icon(type == DeviceType.camera ? Icons.videocam : Icons.watch, color: Theme.of(context).primaryColor)),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(subtitle, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
              ]),
            ),
            Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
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
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14)),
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
                      color: Theme.of(context).primaryColor,
                      strokeWidth: 6,
                    ),
                  ),
                  Icon(Icons.bluetooth, size: 36, color: Theme.of(context).primaryColor),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(svc.scanning ? t(context, 'searching_for_device') : (svc.devices.isNotEmpty ? t(context, 'devices_found') : t(context, 'not_searching')), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 8),
          Text(
            svc.scanning ? t(context, 'make_sure_device_on') : (svc.devices.isNotEmpty ? t(context, 'devices_found_tap_connect') : t(context, 'tap_device_to_start')),
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
          ),

          // discovered devices list
          if (svc.devices.isNotEmpty) ...[
            const SizedBox(height: 12),
            Column(
              children: svc.devices.map((d) {
                return ListTile(
                  tileColor: Theme.of(context).cardColor.withAlpha(20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  title: Text(d.name, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w700)),
                  subtitle: Text(d.type == DeviceType.camera ? t(context, 'in_car_camera') : t(context, 'smartwatch'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
                  trailing: ElevatedButton(
                    onPressed: d.connected ? null : () => context.read<DeviceService>().connect(d.id),
                    style: ElevatedButton.styleFrom(backgroundColor: d.connected ? Theme.of(context).disabledColor : Theme.of(context).primaryColor),
                    child: Text(d.connected ? t(context, 'connected') : t(context, 'connect'), style: GoogleFonts.inter(color: d.connected ? Theme.of(context).colorScheme.onSurface.withAlpha(179) : Theme.of(context).colorScheme.onPrimary)),
                  ),
                );
              }).toList(),
            )
          ]
        ],
      ),
    );
  }

  Widget _instructionItem(BuildContext context, int n, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(radius: 12, backgroundColor: Theme.of(context).primaryColor, child: Text('$n', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 12))),
        const SizedBox(width: 12),
  Expanded(child: Text(text, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204)))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
  return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
        centerTitle: true,
        title: Text(t(context, 'connect_device'), style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
          child: Column(
            children: [
              const SizedBox(height: 6),
              Text(t(context, 'select_device'), style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              Text(t(context, 'choose_device_desc'), textAlign: TextAlign.center, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
              const SizedBox(height: 18),

              _deviceTile(context, DeviceType.camera, t(context, 'in_car_camera'), t(context, 'in_car_camera_sub')),
              _deviceTile(context, DeviceType.smartwatch, t(context, 'smartwatch'), t(context, 'smartwatch_sub')),

              const SizedBox(height: 12),
              _searchCard(context),

              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: Text(t(context, 'instructions'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179), fontWeight: FontWeight.w700))),
              const SizedBox(height: 8),
              _instructionItem(context, 1, t(context, 'instruction_power_on_camera')),
              _instructionItem(context, 2, t(context, 'instruction_keep_phone_close')),
              _instructionItem(context, 3, t(context, 'instruction_tap_connect')),

              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    // manual connect placeholder (named route)
                    Navigator.of(context).pushNamed('/manual_connect');
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text(t(context, 'connect_manually'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(t(context, 'cancel'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204)))),
            ],
          ),
        ),
      ),
    );
  }
}
