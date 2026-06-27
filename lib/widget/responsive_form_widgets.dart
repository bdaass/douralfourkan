import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../responsive_layout.dart';

/// Dropdown field sized appropriately for phone vs desktop web.
class ResponsiveDropdownField<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration? decoration;
  final String? hint;
  final bool alignEnd;

  const ResponsiveDropdownField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.decoration,
    this.hint,
    this.alignEnd = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final field = DropdownButtonFormField<T>(
      value: value,
      isExpanded: true,
      menuMaxHeight: 320,
      decoration: decoration,
      hint: hint != null ? Text(hint!) : null,
      items: items,
      onChanged: onChanged,
      style: TextStyle(
        fontSize: r.sp(15, tablet: 16, desktop: 17),
        color: Colors.black87,
      ),
      dropdownColor: Colors.white,
      borderRadius: BorderRadius.circular(12),
    );

    if (r.isPhone) return field;

    return r.constrainControl(
      field,
      alignment: alignEnd ? Alignment.centerRight : Alignment.center,
    );
  }
}

/// Inline dropdown (no form field) for filter bars on statistics pages.
class ResponsiveInlineDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final EdgeInsetsGeometry? padding;

  const ResponsiveInlineDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;
    final dropdown = Container(
      padding: padding ??
          const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade400),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          menuMaxHeight: 320,
          items: items,
          onChanged: onChanged,
          style: TextStyle(
            fontSize: r.sp(15, tablet: 16, desktop: 17),
            color: Colors.black87,
          ),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );

    if (r.isPhone) {
      return SizedBox(width: double.infinity, child: dropdown);
    }

    return r.constrainControl(dropdown);
  }
}

/// Lays out filter controls in a row on desktop, column on phone.
class ResponsiveFilterRow extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const ResponsiveFilterRow({
    super.key,
    required this.children,
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    if (r.isPhone) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            children[i],
          ],
        ],
      );
    }

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

/// Grey filter chip container used on statistics pages.
BoxDecoration responsiveFilterBoxDecoration(BuildContext context) {
  return BoxDecoration(
    color: Colors.grey.shade200,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: Colors.grey.shade400),
  );
}

InputDecoration responsiveFieldDecoration(
  BuildContext context, {
  required String label,
  required IconData icon,
  Widget? suffix,
}) {
  final r = context.responsive;
  return InputDecoration(
    labelText: label,
    labelStyle: TextStyle(fontSize: r.sp(14, desktop: 16)),
    prefixIcon: Icon(icon, color: AppColors.primary),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.background,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
    contentPadding: EdgeInsets.symmetric(
      horizontal: 16,
      vertical: r.sp(14, desktop: 16),
    ),
  );
}
