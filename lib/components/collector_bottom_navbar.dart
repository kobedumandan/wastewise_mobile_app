import 'package:flutter/material.dart';

class CollectorAppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onItemTap;
  final bool isDark;

  const CollectorAppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onItemTap,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _NavItem(icon: Icons.home_filled, label: "Home"),
      _NavItem(icon: Icons.delete, label: "Collections"),
      _NavItem(icon: Icons.settings_rounded, label: "Settings"),
    ];

    return SafeArea(
      bottom: false,
      minimum: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color.fromARGB(255, 41, 41, 41) : Colors.white,
          borderRadius: BorderRadius.circular(38),
          boxShadow: isDark
              ? []
              : [
                  const BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, .18),
                    blurRadius: 28,
                    spreadRadius: 2,
                    offset: Offset(0, 10),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            items.length,
            (index) => _NavIcon(
              item: items[index],
              isActive: currentIndex == index,
              onTap: () => onItemTap(index),
              isDark: isDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem({required this.icon, required this.label});
}

class _NavIcon extends StatelessWidget {
  final _NavItem item;
  final bool isActive;
  final VoidCallback onTap;
  final bool isDark;

  const _NavIcon({
    required this.item,
    required this.isActive,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isDark ? const Color(0xffd8e6db) : const Color(0xff98a096);
    final activeColor = isDark ? const Color.fromARGB(255, 77, 255, 154) : const Color(0xff0f7024);
    final color = isActive ? activeColor : baseColor;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(item.icon, color: color),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: TextStyle(
              fontFamily: "Poppins",
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

