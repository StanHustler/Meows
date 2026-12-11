import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class TagSuggestion {
  const TagSuggestion({required this.name, this.tagId, this.count});

  final String name;
  final String? tagId;
  final int? count;

  bool get isCreate => tagId == null;
}

class TagAutocompleteMenu extends StatelessWidget {
  const TagAutocompleteMenu({
    super.key,
    required this.suggestions,
    required this.selectedIndex,
    required this.query,
    required this.scrollController,
    required this.onSelect,
    this.width = 284,
  });

  final List<TagSuggestion> suggestions;
  final int selectedIndex;
  final String query;
  final ScrollController scrollController;
  final ValueChanged<TagSuggestion> onSelect;
  final double width;

  static const double _itemExtent = 41;

  @override
  Widget build(BuildContext context) {
    final hasSuggestions = suggestions.isNotEmpty;
    final visibleRows = math.min(suggestions.length, hasSuggestions ? 6 : 0);
    final listHeight = visibleRows * _itemExtent;
    final emptyHeight = !hasSuggestions ? 54.0 : 0.0;
    final height = emptyHeight + listHeight + 34;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadii.medium,
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.08),
              blurRadius: 22,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!hasSuggestions)
              Container(
                height: emptyHeight,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Text(
                  query.isEmpty ? '还没有标签。输入名称即可创建，例如 #灵感' : '没有匹配的标签，可创建新标签',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
            if (hasSuggestions)
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  itemExtent: _itemExtent,
                  itemCount: suggestions.length,
                  itemBuilder: (context, index) {
                    final suggestion = suggestions[index];
                    return _SuggestionRow(
                      suggestion: suggestion,
                      selected: selectedIndex == index,
                      onTap: () => onSelect(suggestion),
                    );
                  },
                ),
              ),
            Container(
              height: 33,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  const _KeyHint('↑↓'),
                  const SizedBox(width: 4),
                  const Text(
                    '选择',
                    style: TextStyle(fontSize: 10, color: AppColors.inkFaint),
                  ),
                  const SizedBox(width: 12),
                  const _KeyHint('↵'),
                  const SizedBox(width: 4),
                  const Text(
                    '确认',
                    style: TextStyle(fontSize: 10, color: AppColors.inkFaint),
                  ),
                  const SizedBox(width: 12),
                  const _KeyHint('esc'),
                  const SizedBox(width: 4),
                  const Text(
                    '关闭',
                    style: TextStyle(fontSize: 10, color: AppColors.inkFaint),
                  ),
                  const Spacer(),
                  const Text(
                    '标签',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatefulWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.selected,
    required this.onTap,
  });

  final TagSuggestion suggestion;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SuggestionRow> createState() => _SuggestionRowState();
}

class _SuggestionRowState extends State<_SuggestionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected || _hovered;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: active ? AppColors.accentWash : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: widget.suggestion.isCreate
                      ? AppColors.accent.withValues(alpha: 0.1)
                      : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: widget.suggestion.isCreate
                    ? const Icon(
                        Icons.add_rounded,
                        size: 14,
                        color: AppColors.accent,
                      )
                    : const Text(
                        '#',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft,
                        ),
                      ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.suggestion.isCreate
                      ? '创建 #${widget.suggestion.name}'
                      : widget.suggestion.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: widget.suggestion.isCreate
                        ? FontWeight.w500
                        : FontWeight.w500,
                    color: widget.suggestion.isCreate
                        ? AppColors.accentStrong
                        : AppColors.ink,
                  ),
                ),
              ),
              if (widget.suggestion.count != null)
                Text(
                  '${widget.suggestion.count}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkFaint,
                  ),
                ),
              if (active)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(
                    Icons.subdirectory_arrow_left_rounded,
                    size: 14,
                    color: AppColors.accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyHint extends StatelessWidget {
  const _KeyHint(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 9,
          height: 1.2,
          fontWeight: FontWeight.w500,
          color: AppColors.inkSoft,
        ),
      ),
    );
  }
}
