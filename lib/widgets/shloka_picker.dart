import 'package:flutter/material.dart';

import '../models/god.dart';
import '../services/locale_service.dart';
import '../utils/constants.dart';
import 'press_scale.dart';

/// Opens the shloka picker sheet for [shlokas] and resolves to the chosen
/// index, or null if the user dismissed it without confirming.
Future<int?> showShlokaPicker(
  BuildContext context, {
  required String godName,
  required List<Shloka> shlokas,
  int initialIndex = 0,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ShlokaPickerSheet(
      godName: godName,
      shlokas: shlokas,
      initialIndex: initialIndex,
    ),
  );
}

class _ShlokaPickerSheet extends StatefulWidget {
  final String godName;
  final List<Shloka> shlokas;
  final int initialIndex;

  const _ShlokaPickerSheet({
    required this.godName,
    required this.shlokas,
    required this.initialIndex,
  });

  @override
  State<_ShlokaPickerSheet> createState() => _ShlokaPickerSheetState();
}

class _ShlokaPickerSheetState extends State<_ShlokaPickerSheet> {
  late int _selected =
      widget.initialIndex.clamp(0, widget.shlokas.length - 1);

  void _select(int i) => setState(() => _selected = i);

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.godName.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: AppColors.primary,
              fontFamilyFallback: ['NotoSans'],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr('choose_shloka_title'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
              fontFamily: 'Poppins',
              fontFamilyFallback: ['NotoSans'],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr('choose_shloka_subtitle'),
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppColors.textMuted,
              fontFamilyFallback: ['NotoSans'],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(Shloka s, int i, String lang) {
    final title = s.titleFor(lang);
    final description = s.descriptionFor(lang);
    final isSelected = i == _selected;

    final radioRow = Row(
      children: [
        Icon(
          isSelected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 20,
          color: isSelected ? AppColors.primary : AppColors.textMuted,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title.isNotEmpty ? title : '${tr('shloka_number')} ${i + 1}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
              fontFamilyFallback: ['NotoSans'],
            ),
          ),
        ),
      ],
    );

    final descriptionText = description.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(left: 28, top: 3),
            child: Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontFamilyFallback: ['NotoSans'],
              ),
            ),
          );

    final textBox = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppGradients.brandSoft,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpec.inputRadius),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        s.textFor(lang),
        style: TextStyle(
          fontSize: 13,
          height: 1.55,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark.withValues(alpha: 0.88),
          fontFamily: 'NotoSans',
          fontFamilyFallback: const ['NotoSans'],
        ),
      ),
    );

    return PressScale(
      onTap: () => _select(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.cardBg : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpec.surfaceRadius),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.divider,
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: isSelected ? AppSpec.brandShadow : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [radioRow, descriptionText, textBox],
        ),
      ),
    );
  }

  Widget _buildList(ScrollController controller, String lang) {
    return Expanded(
      child: ListView.separated(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        itemCount: widget.shlokas.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _buildOption(widget.shlokas[i], i, lang),
      ),
    );
  }

  Widget _buildConfirmButton() {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      child: SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpec.surfaceRadius),
            ),
          ),
          child: Text(
            tr('confirm'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              fontFamilyFallback: ['NotoSans'],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSheetBody(ScrollController controller, String lang) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          _buildHeader(),
          _buildList(controller, lang),
          _buildConfirmButton(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.locale,
      builder: (context, lang, __) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) =>
            _buildSheetBody(scrollController, lang),
      ),
    );
  }
}
