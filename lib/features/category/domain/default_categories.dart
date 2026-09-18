import 'package:flutter/material.dart';

/// Built-in categories seeded on first launch. Each has a fixed ID so seeding
/// is idempotent — re-running the seeder never creates duplicates.
class DefaultCategory {
  const DefaultCategory({
    required this.id,
    required this.name,
    required this.color,
    required this.icon,
  });

  final String id;
  final String name;
  final Color color;
  final IconData icon;
}

const defaultCategories = <DefaultCategory>[
  DefaultCategory(
    id: 'cat_personal',
    name: 'Personal',
    color: Color(0xFF6366F1),
    icon: Icons.person_outline,
  ),
  DefaultCategory(
    id: 'cat_health',
    name: 'Health',
    color: Color(0xFF10B981),
    icon: Icons.favorite_outline,
  ),
  DefaultCategory(
    id: 'cat_work',
    name: 'Work',
    color: Color(0xFF3B82F6),
    icon: Icons.work_outline,
  ),
  DefaultCategory(
    id: 'cat_study',
    name: 'Study',
    color: Color(0xFF8B5CF6),
    icon: Icons.menu_book_outlined,
  ),
  DefaultCategory(
    id: 'cat_finance',
    name: 'Finance',
    color: Color(0xFFF59E0B),
    icon: Icons.account_balance_wallet_outlined,
  ),
  DefaultCategory(
    id: 'cat_home',
    name: 'Home',
    color: Color(0xFFEF4444),
    icon: Icons.home_outlined,
  ),
  DefaultCategory(
    id: 'cat_shopping',
    name: 'Shopping',
    color: Color(0xFFEC4899),
    icon: Icons.shopping_bag_outlined,
  ),
  DefaultCategory(
    id: 'cat_other',
    name: 'Other',
    color: Color(0xFF64748B),
    icon: Icons.category_outlined,
  ),
];
