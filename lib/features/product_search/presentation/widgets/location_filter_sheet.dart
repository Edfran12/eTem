import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../product_search_styles.dart';

Future<void> showLocationFilterSheet({
  required BuildContext context,
  required TextEditingController cityController,
  required TextEditingController postalCodeController,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => LocationFilterSheet(
      cityController: cityController,
      postalCodeController: postalCodeController,
    ),
  );
}

class LocationFilterSheet extends StatelessWidget {
  const LocationFilterSheet({
    required this.cityController,
    required this.postalCodeController,
    super.key,
  });

  final TextEditingController cityController;
  final TextEditingController postalCodeController;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: productSearchBorder,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Localização e filtros',
            style: TextStyle(
              color: AppColors.darkPetrol,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: cityController,
            textCapitalization: TextCapitalization.words,
            decoration: _locationInputDecoration(
              label: 'Cidade',
              icon: Icons.location_city_outlined,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: postalCodeController,
            keyboardType: TextInputType.number,
            decoration: _locationInputDecoration(
              label: 'CEP (opcional)',
              icon: Icons.pin_drop_outlined,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'A busca por CEP e a localização das lojas serão conectadas futuramente.',
            style: TextStyle(color: productSearchMuted, fontSize: 12),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
            ),
            child: const Text('Aplicar filtros'),
          ),
        ],
      ),
    );
  }
}

InputDecoration _locationInputDecoration({
  required String label,
  required IconData icon,
}) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: productSearchBackground,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide.none,
    ),
  );
}
