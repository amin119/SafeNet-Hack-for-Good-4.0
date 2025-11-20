import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
                Icon(icon, color: active ? const Color(0xFFE22323) : const Color(0xFF94A0B6)),
                if (labels) const SizedBox(height: 6),
                if (labels)
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          color: active ? const Color(0xFFE22323) : const Color(0xFF94A0B6),
                          fontSize: 12)),
              ],
            ),
          ),
        ),
      );
    }

    return BottomAppBar(
      color: const Color(0x112B3A51),
      elevation: 0,
      shape: const CircularNotchedRectangle(),
      notchMargin: 6,
      child: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset : 8, left: 8, right: 8, top: 8),
          child: Row(
            children: [
              item(Icons.grid_view, 'Dashboard', 0),
              item(Icons.history, 'History', 1),
              // spacer for FAB center
              SizedBox(width: 56),
              item(Icons.explore, 'Explore', 2),
              item(Icons.settings, 'Settings', 3),
            ],
          ),
        ),
      ),
    );
  }
}
