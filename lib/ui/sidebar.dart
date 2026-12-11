import 'package:flutter/material.dart';

import '../models/note_tag.dart';
import '../state/notes_controller.dart';
import '../theme/app_theme.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.controller,
    required this.onCollapse,
    required this.onSelectAll,
    required this.onSelectTag,
    this.drawerMode = false,
  });

  final NotesController controller;
  final VoidCallback onCollapse;
  final VoidCallback onSelectAll;
  final ValueChanged<String> onSelectTag;
  final bool drawerMode;

  @override
  Widget build(BuildContext context) {
    final counts = controller.tagNoteCounts;
    final hasError = controller.storageError != null;

    return Container(
      width: 268,
      color: AppColors.sidebar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 14, 12),
            child: Row(
              children: [
                const _MeowsMark(),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'meows',
                        style: TextStyle(
                          fontSize: 21,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          color: AppColors.ink,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        '把想法轻轻放下',
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.2,
                          letterSpacing: 0.2,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
                Tooltip(
                  message: drawerMode ? '关闭导航栏' : '收起侧边栏',
                  child: IconButton(
                    onPressed: onCollapse,
                    icon: Icon(
                      drawerMode
                          ? Icons.close_rounded
                          : Icons.keyboard_double_arrow_left_rounded,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(color: AppColors.border),
          ),
          Expanded(
            child: Scrollbar(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
                children: [
                  _NavTile(
                    label: '全部笔记',
                    count: controller.notes.length,
                    icon: Icons.notes_rounded,
                    selected: controller.selectedTagId == null,
                    onTap: onSelectAll,
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                    child: Row(
                      children: [
                        const Text(
                          '标签',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.1,
                            color: AppColors.inkFaint,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '${controller.tags.length}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            height: 1.2,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (controller.tags.isEmpty)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(10, 8, 10, 4),
                      child: Text(
                        '在笔记中输入 # 即可创建标签',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.55,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    )
                  else
                    ...controller.tags.map(
                      (tag) => Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: _TagTile(
                          tag: tag,
                          count: counts[tag.id] ?? 0,
                          selected: controller.selectedTagId == tag.id,
                          onTap: () => onSelectTag(tag.id),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: Row(
              children: [
                _StatusDot(hasError: hasError),
                const SizedBox(width: 7),
                Expanded(
                  child: Tooltip(
                    message: hasError
                        ? controller.storageError!
                        : '所有更改都会即时保存到这台设备',
                    child: Text(
                      hasError ? '保存异常' : '已保存到本地',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.3,
                        color: hasError ? AppColors.danger : AppColors.inkFaint,
                      ),
                    ),
                  ),
                ),
                Text(
                  '${controller.notes.length} 条',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MeowsMark extends StatelessWidget {
  const _MeowsMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Icon(Icons.pets_rounded, color: Colors.white, size: 18),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.hasError});

  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final color = hasError ? AppColors.danger : AppColors.success;
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.24),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.label,
    required this.count,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.ink : AppColors.inkSoft;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.small,
        hoverColor: AppColors.ink.withValues(alpha: 0.04),
        splashColor: AppColors.ink.withValues(alpha: 0.035),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.surface.withValues(alpha: 0.82)
                : Colors.transparent,
            borderRadius: AppRadii.small,
            border: Border.all(
              color: selected ? AppColors.border : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.accent : AppColors.inkFaint,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.3,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: foreground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: selected ? AppColors.inkFaint : AppColors.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagTile extends StatelessWidget {
  const _TagTile({
    required this.tag,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final NoteTag tag;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.small,
        hoverColor: AppColors.ink.withValues(alpha: 0.04),
        splashColor: AppColors.ink.withValues(alpha: 0.035),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentWash : Colors.transparent,
            borderRadius: AppRadii.small,
            border: Border.all(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.16)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                child: Text(
                  '#',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
                    color: selected ? AppColors.accent : AppColors.inkFaint,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  tag.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? AppColors.accentStrong
                        : AppColors.inkSoft,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: selected
                      ? AppColors.accent.withValues(alpha: 0.75)
                      : AppColors.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
