import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/app_snackbar.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../domain/entity/category_params.dart';
import '../../shared/providers.dart';

class CategoriesView extends ConsumerWidget {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(categoriesStreamProvider);

    return Scaffold(
      backgroundColor: scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Categories'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_rounded),
        label: const Text('New category'),
        onPressed: () => _showCreate(context, ref),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (categories) {
          if (categories.isEmpty) {
            return const EmptyState(
              icon: Icons.folder_open_outlined,
              title: 'No categories yet',
              message: 'Create your first category to organize tasks.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final cat = categories[index];
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: shadowSm,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Color(cat.colorValue).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        IconData(
                          cat.iconCodePoint,
                          fontFamily: 'MaterialIcons',
                        ),
                        color: Color(cat.colorValue),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: textPrimary,
                            ),
                          ),
                          if (cat.isDefault)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: subtleFill,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'Built-in',
                                  style: TextStyle(
                                    color: textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!cat.isDefault)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: errorColor,
                        ),
                        onPressed: () async {
                          final repo = ref.read(categoryRepositoryProvider);
                          if (repo == null) return;
                          final result = await repo.deleteCategory(cat.id);
                          if (!context.mounted) return;
                          result.fold(
                            (err) => AppSnackbar.showError(
                              context,
                              err.displayMessage,
                            ),
                            (_) => AppSnackbar.showSuccess(
                              context,
                              'Category deleted',
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showCreate(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    Color pickedColor = _colorPalette.first;
    IconData pickedIcon = _iconPalette.first;

    final result = await showModalBottomSheet<CreateCategoryParams?>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 8,
        ),
        child: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                'New category',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              const Text(
                'Give it a name, color, and icon.',
                style: TextStyle(color: textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.label_outline),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'COLOR',
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _colorPalette.map((c) {
                  final selected = c.toARGB32() == pickedColor.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() => pickedColor = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? textPrimary : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: c.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              const Text(
                'ICON',
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _iconPalette.map((i) {
                  final selected = i.codePoint == pickedIcon.codePoint;
                  return GestureDetector(
                    onTap: () => setState(() => pickedIcon = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? pickedColor.withValues(alpha: 0.15)
                            : subtleFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? pickedColor : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        i,
                        color: selected ? pickedColor : textPrimary,
                        size: 22,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.of(ctx).pop(
                    CreateCategoryParams(
                      name: nameCtrl.text,
                      colorValue: pickedColor.toARGB32(),
                      iconCodePoint: pickedIcon.codePoint,
                    ),
                  );
                },
                child: const Text('Create category'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );

    nameCtrl.dispose();
    if (result == null) return;

    final repo = ref.read(categoryRepositoryProvider);
    if (repo == null) return;
    final res = await repo.createCategory(result);
    if (!context.mounted) return;
    res.fold(
      (err) => AppSnackbar.showError(context, err.displayMessage),
      (_) => AppSnackbar.showSuccess(context, 'Category created'),
    );
  }
}

const _colorPalette = <Color>[
  Color(0xFF10B981),
  Color(0xFF6366F1),
  Color(0xFF0EA5E9),
  Color(0xFF8B5CF6),
  Color(0xFFF59E0B),
  Color(0xFFEF4444),
  Color(0xFFEC4899),
  Color(0xFF14B8A6),
  Color(0xFF64748B),
];

const _iconPalette = <IconData>[
  Icons.person_outline,
  Icons.favorite_outline,
  Icons.work_outline,
  Icons.menu_book_outlined,
  Icons.account_balance_wallet_outlined,
  Icons.home_outlined,
  Icons.shopping_bag_outlined,
  Icons.category_outlined,
  Icons.fitness_center,
  Icons.local_drink_outlined,
  Icons.pets,
  Icons.music_note,
];
