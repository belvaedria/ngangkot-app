import 'package:flutter/material.dart';

import '../../data/models/place_prediction.dart';

enum NavigasiLocationField { origin, destination }

class NavigasiSearchCard extends StatelessWidget {
  const NavigasiSearchCard({
    super.key,
    required this.onBack,
    required this.originController,
    required this.destinationController,
    required this.originFocusNode,
    required this.destinationFocusNode,
    required this.activeField,
    required this.mapPickTarget,
    required this.showDropdown,
    required this.isLoadingPredictions,
    required this.predictions,
    required this.predictionError,
    required this.isUsingCurrentLocation,
    required this.hasOriginText,
    required this.hasDestinationText,
    required this.onOriginChanged,
    required this.onDestinationChanged,
    required this.onClearOrigin,
    required this.onClearDestination,
    required this.onToggleMapPickOrigin,
    required this.onToggleMapPickDestination,
    required this.onCancelMapPick,
    required this.onSelectPrediction,
    required this.onUseCurrentLocation,
  });

  static const Color _blue = Color(0xFF1769E0);
  static const Color _ink = Color(0xFF102A43);
  static const Color _muted = Color(0xFF667B91);
  static const Color _line = Color(0xFFDCE7F4);

  final VoidCallback onBack;
  final TextEditingController originController;
  final TextEditingController destinationController;
  final FocusNode originFocusNode;
  final FocusNode destinationFocusNode;
  final NavigasiLocationField? activeField;
  final NavigasiLocationField? mapPickTarget;
  final bool showDropdown;
  final bool isLoadingPredictions;
  final List<PlacePrediction> predictions;
  final String? predictionError;
  final bool isUsingCurrentLocation;
  final bool hasOriginText;
  final bool hasDestinationText;
  final ValueChanged<String> onOriginChanged;
  final ValueChanged<String> onDestinationChanged;
  final VoidCallback onClearOrigin;
  final VoidCallback onClearDestination;
  final VoidCallback onToggleMapPickOrigin;
  final VoidCallback onToggleMapPickDestination;
  final VoidCallback onCancelMapPick;
  final ValueChanged<PlacePrediction> onSelectPrediction;
  final VoidCallback onUseCurrentLocation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(6, 10, 10, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _line.withValues(alpha: 0.85)),
              boxShadow: [
                BoxShadow(
                  color: _ink.withValues(alpha: 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: _ink,
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LocationInputRow(
                        label: 'Lokasi awal',
                        hintText: 'Ketik lokasi awal atau pilih di peta',
                        controller: originController,
                        focusNode: originFocusNode,
                        leading: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _blue.withValues(alpha: 0.18),
                            border: Border.all(color: _blue, width: 3),
                          ),
                        ),
                        isActiveField:
                            activeField == NavigasiLocationField.origin,
                        isMapPicking:
                            mapPickTarget == NavigasiLocationField.origin,
                        hasText: hasOriginText,
                        onChanged: onOriginChanged,
                        onClear: onClearOrigin,
                        onMapPickTap: onUseCurrentLocation,
                        isGpsButton: true,
                        showMapButton: false,
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 28),
                        child: Divider(height: 10, color: _line),
                      ),
                      _LocationInputRow(
                        label: 'Tujuan',
                        hintText: 'Cari lokasi tujuan',
                        controller: destinationController,
                        focusNode: destinationFocusNode,
                        leading: const Icon(
                          Icons.location_on_rounded,
                          size: 18,
                          color: Color(0xFFEF4444),
                        ),
                        isActiveField:
                            activeField == NavigasiLocationField.destination,
                        isMapPicking:
                            mapPickTarget == NavigasiLocationField.destination,
                        hasText: hasDestinationText,
                        onChanged: onDestinationChanged,
                        onClear: onClearDestination,
                        onMapPickTap: onToggleMapPickDestination,
                        showMapButton: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (mapPickTarget == null) ...[
            const SizedBox(height: 10),
            Center(
              child: Material(
                color: NavigasiSearchCard._blue,
                elevation: 4,
                borderRadius: BorderRadius.circular(30),
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () async {
                    FocusManager.instance.primaryFocus?.unfocus();

                    final target =
                        await showModalBottomSheet<NavigasiLocationField>(
                          context: context,
                          backgroundColor: Colors.white,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(24),
                            ),
                          ),
                          builder: (sheetContext) {
                            return SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Pilih lokasi di peta',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: NavigasiSearchCard._ink,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Tentukan lokasi yang ingin dipilih.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: NavigasiSearchCard._muted,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ListTile(
                                      leading: const Icon(
                                        Icons.radio_button_checked,
                                        color: NavigasiSearchCard._blue,
                                      ),
                                      title: const Text('Lokasi awal'),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                      ),
                                      onTap: () => Navigator.pop(
                                        sheetContext,
                                        NavigasiLocationField.origin,
                                      ),
                                    ),
                                    const Divider(height: 1),
                                    ListTile(
                                      leading: const Icon(
                                        Icons.location_on_rounded,
                                        color: Color(0xFFEF4444),
                                      ),
                                      title: const Text('Tujuan'),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                      ),
                                      onTap: () => Navigator.pop(
                                        sheetContext,
                                        NavigasiLocationField.destination,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );

                    if (!context.mounted) return;

                    if (target == NavigasiLocationField.origin) {
                      onToggleMapPickOrigin();
                    } else if (target == NavigasiLocationField.destination) {
                      onToggleMapPickDestination();
                    }
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.map_outlined, size: 18, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Pilih di peta',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (showDropdown) ...[
            const SizedBox(height: 8),
            _SuggestionsDropdown(
              activeField: activeField,
              isLoading: isLoadingPredictions,
              predictions: predictions,
              errorMessage: predictionError,
              isUsingCurrentLocation: isUsingCurrentLocation,
              onSelectPrediction: onSelectPrediction,
              onUseCurrentLocation: onUseCurrentLocation,
              onPickOnMap: activeField == NavigasiLocationField.origin
                  ? onToggleMapPickOrigin
                  : onToggleMapPickDestination,
            ),
          ] else if (mapPickTarget != null) ...[
            const SizedBox(height: 8),
            _MapPickBanner(target: mapPickTarget!, onCancel: onCancelMapPick),
          ],
        ],
      ),
    );
  }
}

class _LocationInputRow extends StatelessWidget {
  const _LocationInputRow({
    required this.label,
    required this.hintText,
    required this.controller,
    required this.focusNode,
    required this.leading,
    required this.isActiveField,
    required this.isMapPicking,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
    required this.onMapPickTap,
    this.showMapButton = true,
    this.isGpsButton = false,
  });

  final String label;
  final String hintText;
  final TextEditingController controller;
  final FocusNode focusNode;
  final Widget leading;
  final bool isActiveField;
  final bool isMapPicking;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onMapPickTap;
  final bool showMapButton;
  final bool isGpsButton;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 22, child: Center(child: leading)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: NavigasiSearchCard._muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: const TextStyle(
                    color: NavigasiSearchCard._muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 2),
                ),
                style: TextStyle(
                  color: isMapPicking
                      ? NavigasiSearchCard._blue
                      : NavigasiSearchCard._ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (hasText)
          IconButton(
            tooltip: 'Hapus teks',
            visualDensity: VisualDensity.compact,
            onPressed: onClear,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: NavigasiSearchCard._muted,
            ),
          ),
        if (showMapButton)
          IconButton(
            tooltip: isGpsButton
                ? 'Gunakan lokasi perangkat'
                : 'Pilih lokasi di peta',
            visualDensity: VisualDensity.compact,
            onPressed: onMapPickTap,
            icon: Icon(
              isGpsButton ? Icons.my_location_rounded : Icons.map_outlined,
              size: 20,
              color: NavigasiSearchCard._blue,
            ),
          ),
      ],
    );
  }
}

class _SuggestionsDropdown extends StatelessWidget {
  const _SuggestionsDropdown({
    required this.activeField,
    required this.isLoading,
    required this.predictions,
    required this.errorMessage,
    required this.isUsingCurrentLocation,
    required this.onSelectPrediction,
    required this.onUseCurrentLocation,
    required this.onPickOnMap,
  });

  final NavigasiLocationField? activeField;
  final bool isLoading;
  final List<PlacePrediction> predictions;
  final String? errorMessage;
  final bool isUsingCurrentLocation;
  final ValueChanged<PlacePrediction> onSelectPrediction;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onPickOnMap;

  @override
  Widget build(BuildContext context) {
    final maxListHeight = (MediaQuery.sizeOf(context).height * 0.42).clamp(
      240.0,
      360.0,
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 8,
      shadowColor: NavigasiSearchCard._ink.withValues(alpha: 0.14),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxListHeight),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  children: [
                    if (activeField == NavigasiLocationField.origin &&
                        !isUsingCurrentLocation)
                      ListTile(
                        dense: true,
                        leading: const CircleAvatar(
                          radius: 15,
                          backgroundColor: Color(0xFFEFF6FF),
                          child: Icon(
                            Icons.my_location_rounded,
                            size: 16,
                            color: NavigasiSearchCard._blue,
                          ),
                        ),
                        title: const Text(
                          'Lokasi Anda',
                          style: TextStyle(
                            color: NavigasiSearchCard._blue,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: const Text(
                          'Gunakan posisi GPS perangkat saat ini',
                          style: TextStyle(
                            color: NavigasiSearchCard._muted,
                            fontSize: 11,
                          ),
                        ),
                        onTap: onUseCurrentLocation,
                      ),
                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 16,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Mencari lokasi dari Google Maps...',
                              style: TextStyle(
                                color: NavigasiSearchCard._muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    else if (predictions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                        child: Text(
                          'Lokasi tidak ditemukan. Coba kata kunci lain atau pilih di peta.',
                          style: TextStyle(
                            color: NavigasiSearchCard._muted,
                            fontSize: 12,
                          ),
                        ),
                      )
                    else
                      ...predictions.map(
                        (prediction) => ListTile(
                          dense: true,
                          leading: const CircleAvatar(
                            radius: 15,
                            backgroundColor: Color(0xFFF3F6FA),
                            child: Icon(
                              Icons.location_on_outlined,
                              size: 17,
                              color: NavigasiSearchCard._blue,
                            ),
                          ),
                          title: Text(
                            prediction.mainText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: NavigasiSearchCard._ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: prediction.secondaryText.isEmpty
                              ? null
                              : Text(
                                  prediction.secondaryText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: NavigasiSearchCard._muted,
                                    fontSize: 11,
                                  ),
                                ),
                          onTap: () => onSelectPrediction(prediction),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, color: NavigasiSearchCard._line),
              ListTile(
                dense: true,
                leading: const Icon(
                  Icons.add_location_alt_outlined,
                  size: 18,
                  color: NavigasiSearchCard._blue,
                ),
                title: const Text(
                  'Pilih langsung di peta',
                  style: TextStyle(
                    color: NavigasiSearchCard._blue,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: const Text(
                  'Google Maps',
                  style: TextStyle(
                    color: NavigasiSearchCard._muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: onPickOnMap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPickBanner extends StatelessWidget {
  const _MapPickBanner({required this.target, required this.onCancel});

  final NavigasiLocationField target;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final label = target == NavigasiLocationField.origin
        ? 'Lokasi Awal'
        : 'Tujuan';

    return Material(
      color: NavigasiSearchCard._ink,
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            const Icon(Icons.touch_app_rounded, size: 18, color: Colors.white),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Ketuk peta untuk menentukan $label',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF93C5FD),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Batal',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
