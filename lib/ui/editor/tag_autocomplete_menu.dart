import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasSuggestions = suggestions.isNotEmpty;
    final visibleRows = math.min(suggestions.length, hasSuggestions ? 6 : 0);
    final listHeight = visibleRows * _itemExtent;
    final emptyHeight = !hasSuggestions ? 54.0 : 0.0;
    final height = emptyHeight + listHeight + 34;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.popover,
        borderRadius: context.radiusMd,
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasSuggestions)
            SizedBox(
              height: emptyHeight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        LucideIcons.info,
                        size: 14,
                        color: colors.mutedForeground,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        query.isEmpty
                            ? '还没有标签。输入名称即可创建，例如 #灵感'
                            : '没有匹配的标签，可创建新标签',
                      ).small().muted(),
                    ),
                  ],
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
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: colors.muted.withValues(alpha: 0.5),
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: Row(
              children: [
                Text('↑↓ 选择   ↵ 确认   Esc 关闭').xSmall().muted(),
                const Spacer(),
                Text('标签').xSmall().muted(),
              ],
            ),
          ),
        ],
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = widget.selected || _hovered;
    final create = widget.suggestion.isCreate;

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
            color: active ? colors.accent : Colors.transparent,
            borderRadius: context.radiusSm,
          ),
          child: Row(
            children: [
              Icon(
                create ? LucideIcons.plus : LucideIcons.hash,
                size: 14,
                color: active
                    ? colors.accentForeground
                    : colors.mutedForeground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  create
                      ? '创建 #${widget.suggestion.name}'
                      : widget.suggestion.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.small.copyWith(
                    color: active ? colors.accentForeground : colors.foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (widget.suggestion.count != null)
                Text(
                  '${widget.suggestion.count}',
                  style: theme.typography.xSmall.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              if (active)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Icon(
                    LucideIcons.cornerDownLeft,
                    size: 13,
                    color: colors.accentForeground,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
