import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/section_header.dart';
import '../../../../core/utils/validators.dart';
import '../../../category/shared/providers.dart';
import '../../domain/entity/frequency.dart';
import '../../domain/entity/time_of_day_value.dart';
import '../../shared/providers.dart';
import '../notifier/task_form_notifier.dart';
import '../widgets/bs_ad_date_picker_field.dart';
import '../widgets/month_day_picker.dart';
import '../widgets/weekday_picker.dart';

/// Add/Edit task — modernized with grouped section blocks, tighter spacing,
/// pill category chips, and animated show/hide of frequency-specific fields.
class AddTaskView extends ConsumerStatefulWidget {
  const AddTaskView({super.key, this.existingTaskId});

  final String? existingTaskId;

  @override
  ConsumerState<AddTaskView> createState() => _AddTaskViewState();
}

class _AddTaskViewState extends ConsumerState<AddTaskView> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _hydrated = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime(BuildContext context) async {
    final current = ref.read(taskFormNotifierProvider).time;
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (result == null) return;
    ref.read(taskFormNotifierProvider.notifier).setTime(
          TimeOfDayValue(hour: result.hour, minute: result.minute),
        );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.existingTaskId != null && !_hydrated) {
      _hydrated = true;
      Future.microtask(() {
        final tasks = ref.read(tasksStreamProvider).value ?? const [];
        for (final task in tasks) {
          if (task.id == widget.existingTaskId) {
            ref.read(taskFormNotifierProvider.notifier).hydrateFrom(task);
            _titleCtrl.text = task.title;
            _descCtrl.text = task.description;
            break;
          }
        }
      });
    }
    if (widget.existingTaskId == null && !_hydrated) {
      _hydrated = true;
      Future.microtask(
        () => ref.read(taskFormNotifierProvider.notifier).reset(),
      );
    }

    ref.listen(taskFormNotifierProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        AppSnackbar.showError(context, next.error!.displayMessage);
      }
      if (next.saved && !(prev?.saved ?? false)) {
        AppSnackbar.showSuccess(
          context,
          widget.existingTaskId == null ? 'Task added' : 'Task updated',
        );
        Navigator.of(context).pop(true);
      }
    });

    final state = ref.watch(taskFormNotifierProvider);
    final categories =
        ref.watch(categoriesStreamProvider).value ?? const [];

    return Scaffold(
      backgroundColor: scaffoldBackground,
      appBar: AppBar(
        title: Text(
          widget.existingTaskId == null ? 'New task' : 'Edit task',
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            children: [
              // ---- Title + description --------------------------------
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _titleCtrl,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'What are you doing?',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                      validator: Validators.taskTitle,
                      onChanged: ref
                          .read(taskFormNotifierProvider.notifier)
                          .setTitle,
                    ),
                    const Divider(height: 20),
                    TextFormField(
                      controller: _descCtrl,
                      minLines: 1,
                      maxLines: 5,
                      style: const TextStyle(
                        fontSize: 14,
                        color: textSecondary,
                        height: 1.4,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Add a note (optional)',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: ref
                          .read(taskFormNotifierProvider.notifier)
                          .setDescription,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ---- When ------------------------------------------------
              const SectionHeader(label: 'When'),
              const SizedBox(height: 10),
              BsAdDatePickerField(
                date: state.date ?? DateTime.now(),
                onChanged:
                    ref.read(taskFormNotifierProvider.notifier).setDate,
              ),
              const SizedBox(height: 10),
              _TimeRow(
                time: state.time,
                onTap: () => _pickTime(context),
              ),
              const SizedBox(height: 20),

              // ---- Category --------------------------------------------
              const SectionHeader(label: 'Category'),
              const SizedBox(height: 10),
              _SectionCard(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in categories)
                      _CategoryChip(
                        name: cat.name,
                        icon: IconData(
                          cat.iconCodePoint,
                          fontFamily: 'MaterialIcons',
                        ),
                        color: Color(cat.colorValue),
                        selected: state.categoryId == cat.id,
                        onTap: () => ref
                            .read(taskFormNotifierProvider.notifier)
                            .setCategory(cat.id),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ---- Frequency -------------------------------------------
              const SectionHeader(label: 'Frequency'),
              const SizedBox(height: 10),
              _FrequencyPicker(
                selected: state.frequency,
                onChanged: (f) => ref
                    .read(taskFormNotifierProvider.notifier)
                    .setFrequency(f),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => SizeTransition(
                  sizeFactor: anim,
                  axisAlignment: -1,
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: _FrequencyExtras(
                  key: ValueKey(state.frequency),
                  state: state,
                  ref: ref,
                ),
              ),
              const SizedBox(height: 8),

              ElevatedButton.icon(
                icon: state.submitting
                    ? const SizedBox.shrink()
                    : const Icon(Icons.check_rounded),
                label: state.submitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        widget.existingTaskId == null
                            ? 'Add task'
                            : 'Save changes',
                      ),
                onPressed: state.submitting || !state.isValid
                    ? null
                    : () async {
                        if (!_formKey.currentState!.validate()) return;
                        await ref
                            .read(taskFormNotifierProvider.notifier)
                            .submit();
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.time, required this.onTap});

  final TimeOfDayValue time;
  final VoidCallback onTap;

  String _format() {
    final period = time.hour >= 12 ? 'PM' : 'AM';
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(color: borderColor),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.access_time_rounded,
                  color: warningColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Time',
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _format(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.name,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : subtleFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              name,
              style: TextStyle(
                color: selected ? color : textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FrequencyPicker extends StatelessWidget {
  const _FrequencyPicker({
    required this.selected,
    required this.onChanged,
  });

  final Frequency selected;
  final ValueChanged<Frequency> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: subtleFill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final f in Frequency.values)
            Expanded(
              child: _SegmentedItem(
                label: f.label,
                selected: selected == f,
                onTap: () => onChanged(f),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentedItem extends StatelessWidget {
  const _SegmentedItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? cardColor : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: selected ? shadowSm : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? textPrimary : textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _FrequencyExtras extends StatelessWidget {
  const _FrequencyExtras({
    super.key,
    required this.state,
    required this.ref,
  });

  final TaskFormState state;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    switch (state.frequency) {
      case Frequency.weekly:
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Repeat on',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 10),
                WeekdayPicker(
                  selected: state.weekdays,
                  onChanged: ref
                      .read(taskFormNotifierProvider.notifier)
                      .setWeekdays,
                ),
              ],
            ),
          ),
        );
      case Frequency.monthly:
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Days of the month',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 12),
                MonthDayPicker(
                  selected: state.daysOfMonth,
                  onChanged: ref
                      .read(taskFormNotifierProvider.notifier)
                      .setDaysOfMonth,
                ),
              ],
            ),
          ),
        );
      case Frequency.daily:
      case Frequency.once:
        return const SizedBox(height: 16);
    }
  }
}
