import 'package:flutter/material.dart';

import '../../data/models/place_prediction.dart';

class PlacePredictionTile extends StatelessWidget {
  const PlacePredictionTile({
    super.key,
    required this.prediction,
    required this.onSelect,
  });

  final PlacePrediction prediction;
  final ValueChanged<PlacePrediction> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      leading: CircleAvatar(
        radius: 15,
        backgroundColor: colors.primary.withValues(alpha: .09),
        child: Icon(
          Icons.location_on_outlined,
          size: 17,
          color: colors.primary,
        ),
      ),
      title: Text(
        prediction.mainText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: prediction.secondaryText.isEmpty
          ? null
          : Text(
              prediction.secondaryText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11),
            ),
      onTap: () => onSelect(prediction),
    );
  }
}
