import 'package:flutter/material.dart';
import '../../shared/widgets/lg/lg_button.dart';

class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool outlined;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return LgButton(
      label: label,
      icon: icon,
      loading: isLoading,
      onPressed: onPressed,
      fullWidth: true,
      size: LgButtonSize.lg,
      variant: outlined ? LgButtonVariant.secondary : LgButtonVariant.accent,
    );
  }
}
