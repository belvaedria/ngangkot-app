import 'package:flutter/material.dart';

import '../../data/models/place_prediction.dart';
import '../route_colors.dart';

class DestinationSection extends StatelessWidget {
  const DestinationSection({
    super.key,
    required this.title,
    required this.icon,
    required this.places,
    required this.onSelect,
    this.action,
    this.status,
  });

  final String title;
  final IconData icon;
  final Iterable<PlaceSelection> places;
  final ValueChanged<PlaceSelection> onSelect;
  final Widget? action;
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            ?action,
          ],
        ),
        if (action == null) const SizedBox(height: 8),
        if (status != null)
          status!
        else
          for (final place in places)
            InkWell(
              onTap: () => onSelect(place),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: colors.routeIconBackground,
                      child: Icon(
                        icon,
                        size: 18,
                        color: colors.isDark
                            ? colors.onPrimaryContainer
                            : colors.routeAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            place.formattedAddress,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.onSurfaceVariant,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
