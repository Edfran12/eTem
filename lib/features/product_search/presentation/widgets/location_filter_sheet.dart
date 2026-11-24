import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/cep_location_service.dart';

Future<void> showLocationFilterSheet({
  required BuildContext context,
  required TextEditingController cityController,
  required TextEditingController postalCodeController,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: isDark ? const Color(0xFF092427) : Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => LocationFilterSheet(
      cityController: cityController,
      postalCodeController: postalCodeController,
    ),
  );
}

class LocationFilterSheet extends StatefulWidget {
  const LocationFilterSheet({
    required this.cityController,
    required this.postalCodeController,
    super.key,
  });

  final TextEditingController cityController;
  final TextEditingController postalCodeController;

  @override
  State<LocationFilterSheet> createState() => _LocationFilterSheetState();
}

class _LocationFilterSheetState extends State<LocationFilterSheet> {
  static const List<double?> _radiusOptions = [null, 2, 5, 10, 20];

  bool _isLoadingCep = false;
  String? _cepStatusMessage;
  bool _cepStatusIsError = false;
  String _resolvedState = UserLocationStore.locationNotifier.value.state;
  String _resolvedNeighborhood =
      UserLocationStore.locationNotifier.value.neighborhood;
  double _latitude = UserLocationStore.locationNotifier.value.latitude;
  double _longitude = UserLocationStore.locationNotifier.value.longitude;
  double? _selectedRadiusKm =
      UserLocationStore.locationNotifier.value.maxDistanceKm;
  bool _allCities = UserLocationStore.locationNotifier.value.allCities;
  String _lastLookedUpDigits = CepLocationService.normalizeCep(
    UserLocationStore.locationNotifier.value.postalCode,
  );

  @override
  void initState() {
    super.initState();
    final saved = UserLocationStore.locationNotifier.value;
    if (widget.postalCodeController.text.trim().isEmpty &&
        saved.postalCode.isNotEmpty) {
      widget.postalCodeController.text = saved.formattedCep;
    }
    if (widget.cityController.text.trim().isEmpty && saved.city.isNotEmpty) {
      widget.cityController.text = saved.state.isNotEmpty
          ? '${saved.city} - ${saved.state}'
          : saved.city;
    }
    if (saved.hasCep) {
      _cepStatusMessage =
          '${saved.neighborhood.isNotEmpty ? '${saved.neighborhood}, ' : ''}${saved.city} - ${saved.state}';
    }
  }

  Future<void> _lookupCep({bool showInvalidError = true}) async {
    final digits = CepLocationService.normalizeCep(
      widget.postalCodeController.text,
    );
    if (digits.length != 8) {
      if (showInvalidError && mounted) {
        setState(() {
          _cepStatusIsError = true;
          _cepStatusMessage = 'Digite um CEP completo com 8 dígitos.';
        });
      }
      return;
    }

    setState(() {
      _isLoadingCep = true;
      _cepStatusIsError = false;
      _cepStatusMessage = 'Consultando CEP...';
    });

    final result = await CepLocationService.lookupCep(digits);
    if (!mounted) return;

    if (result == null) {
      setState(() {
        _isLoadingCep = false;
        _cepStatusIsError = true;
        _cepStatusMessage =
            'Não foi possível localizar esse CEP. Verifique os números.';
      });
      return;
    }

    _lastLookedUpDigits = digits;
    widget.postalCodeController.value = TextEditingValue(
      text: result.cep,
      selection: TextSelection.collapsed(offset: result.cep.length),
    );
    final cityWithState = result.state.isNotEmpty
        ? '${result.city} - ${result.state}'
        : result.city;
    widget.cityController.text = cityWithState;

    setState(() {
      _isLoadingCep = false;
      _cepStatusIsError = false;
      _allCities = false;
      _resolvedState = result.state;
      _resolvedNeighborhood = result.neighborhood;
      _latitude = result.coordinates.latitude;
      _longitude = result.coordinates.longitude;
      final parts = [
        if (result.street.isNotEmpty) result.street,
        if (result.neighborhood.isNotEmpty) result.neighborhood,
        cityWithState,
      ];
      _cepStatusMessage = 'Local encontrado: ${parts.join(' • ')}';
    });
  }

  Future<void> _applyLocation() async {
    final digits = CepLocationService.normalizeCep(
      widget.postalCodeController.text,
    );
    if (digits.length == 8 && digits != _lastLookedUpDigits) {
      await _lookupCep(showInvalidError: false);
    }

    final rawCity = widget.cityController.text.trim();
    var cityName = rawCity;
    var stateCode = _resolvedState;
    if (rawCity.contains(' - ')) {
      final split = rawCity.split(' - ');
      cityName = split.first.trim();
      if (split.length > 1 && split[1].trim().length <= 3) {
        stateCode = split[1].trim().toUpperCase();
      }
    } else if (rawCity.toLowerCase().contains('toda')) {
      _allCities = true;
      cityName = '';
    }

    // Se o usuário editou cidade/bairro manualmente sem CEP, tenta resolver coordenadas
    if (digits.length != 8 && cityName.isNotEmpty && !_allCities) {
      final resolved =
          CepLocationService.resolveCoordinatesSync(
            neighborhood: _resolvedNeighborhood,
            city: cityName,
          ) ??
          await CepLocationService.geocodeAddress(
            neighborhood: _resolvedNeighborhood,
            city: cityName,
            state: stateCode,
          );
      if (resolved != null) {
        _latitude = resolved.latitude;
        _longitude = resolved.longitude;
      }
    }

    final nextState = UserLocationState(
      postalCode: digits.length == 8
          ? CepLocationService.formatCep(digits)
          : '',
      city: cityName.isEmpty && !_allCities ? 'Feira de Santana' : cityName,
      state: stateCode.isEmpty && cityName == 'Feira de Santana'
          ? 'BA'
          : stateCode,
      neighborhood: digits.length == 8 ? _resolvedNeighborhood : '',
      latitude: _latitude,
      longitude: _longitude,
      maxDistanceKm: _selectedRadiusKm,
      allCities: _allCities,
    );

    await UserLocationStore.update(nextState);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _resetDefaultLocation() async {
    widget.postalCodeController.clear();
    widget.cityController.text = 'Feira de Santana - BA';
    _lastLookedUpDigits = '';
    setState(() {
      _cepStatusMessage = null;
      _cepStatusIsError = false;
      _resolvedState = 'BA';
      _resolvedNeighborhood = '';
      _latitude = CepLocationService.defaultUserLatitude;
      _longitude = CepLocationService.defaultUserLongitude;
      _selectedRadiusKm = null;
      _allCities = false;
    });
    await UserLocationStore.resetToDefault();
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    final inputFill = isDark
        ? const Color(0xFF0E3437)
        : const Color(0xFFF4F8F6);
    final borderColor = isDark
        ? const Color(0xFF1A474B)
        : const Color(0xFFDCECE5);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Icon(Icons.location_on_rounded, color: accentGreen, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sua localização por CEP',
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (UserLocationStore.locationNotifier.value.hasCep ||
                    _selectedRadiusKm != null)
                  TextButton(
                    onPressed: _resetDefaultLocation,
                    child: Text(
                      'Limpar',
                      style: TextStyle(
                        color: accentGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Informe seu CEP para calcular a distância exata em km até cada loja.',
              style: TextStyle(color: mutedColor, fontSize: 12.5),
            ),
            const SizedBox(height: 16),

            // Campo de CEP com botão de busca instantânea
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.postalCodeController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: _locationInputDecoration(
                      label: 'CEP (ex: 44077-240)',
                      icon: Icons.pin_drop_outlined,
                      fillColor: inputFill,
                      borderColor: borderColor,
                      labelColor: mutedColor,
                      iconColor: accentGreen,
                    ),
                    onChanged: (value) {
                      final digits = CepLocationService.normalizeCep(value);
                      if (digits.length == 8 && digits != _lastLookedUpDigits) {
                        _lookupCep(showInvalidError: false);
                      }
                    },
                    onSubmitted: (_) => _lookupCep(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 54,
                  child: OutlinedButton(
                    onPressed: _isLoadingCep ? null : _lookupCep,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accentGreen,
                      side: BorderSide(color: accentGreen),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: _isLoadingCep
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: accentGreen,
                            ),
                          )
                        : const Text(
                            'Buscar',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ],
            ),

            if (_cepStatusMessage != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: _cepStatusIsError
                      ? Colors.redAccent.withValues(alpha: 0.12)
                      : accentGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _cepStatusIsError
                        ? Colors.redAccent.withValues(alpha: 0.35)
                        : accentGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _cepStatusIsError
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_rounded,
                      size: 16,
                      color: _cepStatusIsError
                          ? Colors.redAccent
                          : accentGreen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _cepStatusMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _cepStatusIsError
                              ? Colors.redAccent
                              : titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Campo Cidade / Estado
            TextField(
              controller: widget.cityController,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w600,
              ),
              decoration: _locationInputDecoration(
                label: 'Cidade',
                icon: Icons.location_city_outlined,
                fillColor: inputFill,
                borderColor: borderColor,
                labelColor: mutedColor,
                iconColor: accentGreen,
              ),
              onChanged: (_) {
                if (_allCities) setState(() => _allCities = false);
              },
            ),

            const SizedBox(height: 14),
            Text(
              'Distância máxima das lojas',
              style: TextStyle(
                color: titleColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _radiusOptions.map((km) {
                final selected = !_allCities && _selectedRadiusKm == km;
                final label = km == null
                    ? 'Toda a cidade'
                    : 'Até ${km.toStringAsFixed(0)} km';
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _allCities = false;
                      _selectedRadiusKm = km;
                    });
                  },
                  selectedColor: accentGreen,
                  backgroundColor: inputFill,
                  side: BorderSide(color: selected ? accentGreen : borderColor),
                  labelStyle: TextStyle(
                    color: selected
                        ? (isDark ? const Color(0xFF03211E) : Colors.white)
                        : titleColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 18),
            FilledButton(
              onPressed: _isLoadingCep ? null : _applyLocation,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Aplicar localização',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration _locationInputDecoration({
  required String label,
  required IconData icon,
  required Color fillColor,
  required Color borderColor,
  required Color labelColor,
  required Color iconColor,
}) {
  return InputDecoration(
    labelText: label,
    labelStyle: TextStyle(color: labelColor, fontSize: 13),
    prefixIcon: Icon(icon, color: iconColor),
    filled: true,
    fillColor: fillColor,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(color: borderColor),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(color: borderColor),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(color: iconColor, width: 1.5),
    ),
  );
}
