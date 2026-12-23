import 'package:material_ui/material_ui.dart';

/// The familiar Indian vegetarian / non-vegetarian food mark: a green or red
/// dot inside a matching square outline.
class DietaryMark extends StatelessWidget {
  const DietaryMark({
    super.key,
    required this.isVegetarian,
    this.size = 16,
    this.showLabel = false,
  });

  final bool isVegetarian;
  final double size;
  final bool showLabel;

  static const Color vegetarianColor = Color(0xFF2E7D32);
  static const Color nonVegetarianColor = Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    final color = isVegetarian ? vegetarianColor : nonVegetarianColor;
    final label = isVegetarian ? 'Vegetarian' : 'Non-vegetarian';
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.6),
        borderRadius: BorderRadius.circular(3),
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * 0.48,
        height: size * 0.48,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
    return Semantics(
      label: label,
      child: showLabel
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                mark,
                const SizedBox(width: 6),
                Text(label, style: Theme.of(context).textTheme.labelMedium),
              ],
            )
          : mark,
    );
  }
}
