import 'package:shadcn_flutter/shadcn_flutter.dart';

/// An icon-only top bar action without the ghost button's outer hover fill.
///
/// The icon uses the same visual height as the top bar title so both read as
/// one line, while the button keeps its normal hit area.
class ChromeIconButton extends StatelessWidget {
  const ChromeIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  static const double iconSize = 16;

  /// Half of the difference between the button hit area and the icon, so
  /// top bar icons can be optically aligned with adjacent content.
  static const double iconInset = 8;

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  static Decoration _flatDecoration(
    BuildContext context,
    Set<WidgetState> states,
    Decoration value,
  ) => const BoxDecoration();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      tooltip: (context) => TooltipContainer(child: Text(tooltip)),
      child: ComponentTheme<GhostButtonTheme>(
        data: GhostButtonTheme(decoration: _flatDecoration),
        child: IconButton.ghost(
          icon: Icon(icon, size: iconSize),
          onPressed: onPressed,
          size: ButtonSize.normal,
        ),
      ),
    );
  }
}
