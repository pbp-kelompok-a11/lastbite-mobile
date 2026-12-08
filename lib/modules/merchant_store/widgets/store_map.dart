import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/merchant_store.dart';
import '../services/merchant_store_api.dart';
import 'merchant_styles.dart';

/// Peta OpenStreetMap berisi titik lokasi pencarian, lingkaran radius,
/// dan penanda setiap toko yang punya koordinat.
class StoreMap extends StatelessWidget {
  const StoreMap({
    super.key,
    required this.stores,
    required this.center,
    required this.radiusKm,
    required this.selectedStoreId,
    required this.onSelectStore,
  });

  final List<MerchantStore> stores;
  final SearchLocation center;
  final int? radiusKm;
  final int? selectedStoreId;
  final ValueChanged<MerchantStore> onSelectStore;

  /// Zoom awal mengikuti radius supaya lingkarannya muat di layar.
  double get _zoom {
    switch (radiusKm) {
      case 1:
        return 14;
      case 3:
        return 13;
      case 5:
        return 12;
      default:
        return 13;
    }
  }

  @override
  Widget build(BuildContext context) {
    final centerPoint = LatLng(center.latitude, center.longitude);
    final radius = radiusKm;
    return FlutterMap(
      options: MapOptions(
        initialCenter: centerPoint,
        initialZoom: _zoom,
        minZoom: 5,
        maxZoom: 18,
        interactionOptions: const InteractionOptions(
          // Peta tidak perlu bisa diputar.
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'id.lastbite.lastbite_mobile',
        ),
        if (radius != null)
          CircleLayer(
            circles: [
              CircleMarker(
                point: centerPoint,
                radius: radius * 1000,
                useRadiusInMeter: true,
                color: const Color(0x1A123F32),
                borderColor: MerchantStyles.ink,
                borderStrokeWidth: 1.5,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final store in stores)
              if (store.hasCoordinates)
                Marker(
                  point: LatLng(store.latitude!, store.longitude!),
                  width: 40,
                  height: 40,
                  child: _StoreMarker(
                    store: store,
                    selected: store.id == selectedStoreId,
                    onTap: () => onSelectStore(store),
                  ),
                ),
            Marker(
              point: centerPoint,
              width: 22,
              height: 22,
              child: const _CenterMarker(),
            ),
          ],
        ),
        const _OsmAttribution(),
      ],
    );
  }
}

class _StoreMarker extends StatelessWidget {
  const _StoreMarker({
    required this.store,
    required this.selected,
    required this.onTap,
  });

  final MerchantStore store;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: store.name,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? MerchantStyles.lime : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: MerchantStyles.ink, width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), blurRadius: 4),
            ],
          ),
          child: const Icon(
            Icons.storefront,
            size: 20,
            color: MerchantStyles.ink,
          ),
        ),
      ),
    );
  }
}

class _CenterMarker extends StatelessWidget {
  const _CenterMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2F6FED),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 4),
        ],
      ),
    );
  }
}

/// Kebijakan OpenStreetMap mewajibkan atribusi di atas peta.
class _OsmAttribution extends StatelessWidget {
  const _OsmAttribution();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        margin: const EdgeInsets.all(6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xCCFFFFFF),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '© OpenStreetMap contributors',
          style: MerchantStyles.body.copyWith(fontSize: 10),
        ),
      ),
    );
  }
}