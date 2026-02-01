import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onStatsTap;
  final VoidCallback? onProfileTap;
  final VoidCallback? onThemeToggle;

  const CustomAppBar({
    required this.title,
    this.onStatsTap,
    this.onProfileTap,
    this.onThemeToggle,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

