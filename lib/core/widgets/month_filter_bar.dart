import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Русские месяцы в стиле приложения: для чипов — коротко, для итогов — полностью.
const List<String> monthNamesShort = [
  'ЯНВ',
  'ФЕВ',
  'МАР',
  'АПР',
  'МАЙ',
  'ИЮН',
  'ИЮЛ',
  'АВГ',
  'СЕН',
  'ОКТ',
  'НОЯ',
  'ДЕК',
];

const List<String> monthNamesFull = [
  'ЯНВАРЬ',
  'ФЕВРАЛЬ',
  'МАРТ',
  'АПРЕЛЬ',
  'МАЙ',
  'ИЮНЬ',
  'ИЮЛЬ',
  'АВГУСТ',
  'СЕНТЯБРЬ',
  'ОКТЯБРЬ',
  'НОЯБРЬ',
  'ДЕКАБРЬ',
];

/// «МАЙ 26» — короткая подпись месяца для чипа.
String monthChipLabel(DateTime month) =>
    '${monthNamesShort[month.month - 1]} ${twoDigitYear(month.year)}';

/// «МАЙ 2026» — полная подпись для заголовков итогов.
String monthFullLabel(DateTime month) =>
    '${monthNamesFull[month.month - 1]} ${month.year}';

String twoDigitYear(int year) => '${year % 100}'.padLeft(2, '0');

/// Нормализует дату к первому числу месяца — так месяцы сравниваются корректно.
DateTime monthStart(DateTime date) => DateTime(date.year, date.month);

/// Уникальные месяцы из дат, новые сверху.
List<DateTime> monthsFromDates(Iterable<DateTime> dates) {
  final Set<DateTime> unique = dates.map(monthStart).toSet();
  final List<DateTime> months = unique.toList()..sort((a, b) => b.compareTo(a));
  return months;
}

/// Проверяет, попадает ли дата в месяц [month] (null — без фильтра).
bool isInMonth(DateTime date, DateTime? month) {
  if (month == null) return true;
  return date.year == month.year && date.month == month.month;
}

/// Горизонтальная лента фильтра по месяцам: «ВСЁ» + месяцы из данных.
class MonthFilterBar extends StatelessWidget {
  final List<DateTime> months;
  final DateTime? selected;

  /// null — выбрано «ВСЁ».
  final ValueChanged<DateTime?> onSelected;
  final Color accent;

  const MonthFilterBar({
    super.key,
    required this.months,
    required this.selected,
    required this.onSelected,
    this.accent = AppColors.mainPlum,
  });

  @override
  Widget build(BuildContext context) {
    if (months.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _MonthChip(
            label: 'ВСЁ',
            isSelected: selected == null,
            accent: accent,
            onTap: () => onSelected(null),
          ),
          ...months.map(
            (month) => _MonthChip(
              label: monthChipLabel(month),
              isSelected:
                  selected != null &&
                  selected!.year == month.year &&
                  selected!.month == month.month,
              accent: accent,
              onTap: () => onSelected(month),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  const _MonthChip({
    required this.label,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: isSelected ? AppGradients.primary : null,
            color: isSelected ? null : AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? AppColors.textPrimary.withValues(alpha: 0.18)
                  : accent.withValues(alpha: 0.25),
              width: 1.2,
            ),
            boxShadow: isSelected
                ? appShadow(accent, blur: 18, y: 6)
                : const <BoxShadow>[],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? AppColors.textPrimary
                  : AppColors.textSecondary.withValues(alpha: 0.85),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
    );
  }
}
