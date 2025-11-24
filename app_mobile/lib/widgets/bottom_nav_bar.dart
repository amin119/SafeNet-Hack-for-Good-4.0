import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization.dart';

/// A responsive bottom navigation bar that respects safe area insets and
/// adapts to narrow screens. Intended to be used with a center FAB (notch).
class BottomNavBar extends StatelessWidget implements PreferredSizeWidget {
  final int currentIndex;
  final void Function(int) onTap;
  final bool showLabels;

  const BottomNavBar({super.key, this.currentIndex = 0, required this.onTap, this.showLabels = true});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom;
    final availableWidth = media.size.width;
    // Auto-hide labels on very narrow screens
    final labels = showLabels && availableWidth > 360;

    Widget item(IconData icon, String label, int idx) {
      final active = idx == currentIndex;
      return Expanded(
        child: InkWell(
          onTap: () => onTap(idx),
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ensure icon has a minimum tappable area (48x48 logical px)
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Icon(icon, color: active ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.onSurface.withAlpha(153)),
                  ),
                ),
                if (labels) const SizedBox(height: 6),
                if (labels)
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          color: active ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.onSurface.withAlpha(153),
                          fontSize: 12)),
              ],
            ),
          ),
        ),
      );
    }

    return BottomAppBar(
  color: Theme.of(context).cardColor.withAlpha(15),
      elevation: 0,
      shape: const CircularNotchedRectangle(),
      notchMargin: 6,
      child: SafeArea(
        top: false,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset : 8, left: 8, right: 8, top: 8),
          child: Row(
            children: [
              item(Icons.grid_view, t(context, 'dashboard'), 0),
              item(Icons.history, t(context, 'history'), 1),
              // spacer for FAB center - use proportional spacing so the layout looks correct on high-DPI emulators
              SizedBox(width: (availableWidth * 0.14).clamp(48.0, 84.0)),
              item(Icons.explore, t(context, 'explore'), 2),
              item(Icons.contact_phone, t(context, 'emergency_contacts'), 3),
            ],
          ),
        ),
      ),
    );
  }
}
