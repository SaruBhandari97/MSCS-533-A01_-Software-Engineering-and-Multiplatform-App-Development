import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum MeasureFamily { length, weight, temperature }
enum SystemFilter { metric, imperial, all }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  MeasureFamily _family = MeasureFamily.length;
  SystemFilter _systemFilter = SystemFilter.all;

  final TextEditingController _inputCtrl = TextEditingController(text: '1');
  String? _fromUnit;
  String? _toUnit;
  String _result = '';

  static const Map<MeasureFamily, Map<String, UnitMeta>> _units = {
    MeasureFamily.length: {
      'meter (m)': UnitMeta(system: 'Metric', factorToBase: 1.0),
      'kilometer (km)': UnitMeta(system: 'Metric', factorToBase: 1000.0),
      'inch (in)': UnitMeta(system: 'Imperial', factorToBase: 0.0254),
      'mile (mi)': UnitMeta(system: 'Imperial', factorToBase: 1609.344),
    },
    MeasureFamily.weight: {
      'kilogram (kg)': UnitMeta(system: 'Metric', factorToBase: 1.0),
      'gram (g)': UnitMeta(system: 'Metric', factorToBase: 0.001),
      'pound (lb)': UnitMeta(system: 'Imperial', factorToBase: 0.45359237),
      'ounce (oz)': UnitMeta(system: 'Imperial', factorToBase: 0.028349523125),
    },
    MeasureFamily.temperature: {
      'Celsius (°C)': UnitMeta(system: 'Metric', factorToBase: 1.0),
      'Fahrenheit (°F)': UnitMeta(system: 'Imperial', factorToBase: 1.0),
      'Kelvin (K)': UnitMeta(system: 'Metric', factorToBase: 1.0),
    },
  };

  @override
  void initState() {
    super.initState();
    _resetUnitsForFamily();
  }

  void _resetUnitsForFamily() {
    final available = _filteredUnitsForFamily(_family);
    setState(() {
      _fromUnit = available.isNotEmpty ? available.first : null;
      _toUnit = available.length > 1 ? available[1] : available.firstOrNull;
      _result = '';
    });
  }

  List<String> _filteredUnitsForFamily(MeasureFamily family) {
    final allUnits = _units[family]!.entries
        .map((e) => (e.key, e.value.system))
        .toList(growable: false);

    switch (_systemFilter) {
      case SystemFilter.metric:
        return [for (final u in allUnits) if (u.$2 == 'Metric') u.$1];
      case SystemFilter.imperial:
        return [for (final u in allUnits) if (u.$2 == 'Imperial') u.$1];
      case SystemFilter.all:
        return [for (final u in allUnits) u.$1];
    }
  }

  void _convert() {
    final input = double.tryParse(_inputCtrl.text.trim());
    if (input == null) {
      setState(() => _result = 'Enter a valid number.');
      return;
    }
    if (_fromUnit == null || _toUnit == null) return;

    double output;
    if (_family == MeasureFamily.temperature) {
      output = _convertTemperature(input, _fromUnit!, _toUnit!);
    } else {
      output = _convertLinear(input, _family, _fromUnit!, _toUnit!);
    }

    setState(() => _result = _formatNumber(output));
  }

  double _convertLinear(double value, MeasureFamily family, String from, String to) {
    final map = _units[family]!;
    final toBase = map[from]!.factorToBase;
    final fromBase = map[to]!.factorToBase;
    return value * toBase / fromBase;
  }

  double _convertTemperature(double value, String from, String to) {
    double celsius;
    if (from.startsWith('Celsius')) {
      celsius = value;
    } else if (from.startsWith('Fahrenheit')) {
      celsius = (value - 32) * 5 / 9;
    } else {
      celsius = value - 273.15;
    }
    if (to.startsWith('Celsius')) return celsius;
    if (to.startsWith('Fahrenheit')) return celsius * 9 / 5 + 32;
    return celsius + 273.15;
  }

  String _formatNumber(double n) {
    final s = n.toStringAsFixed(8);
    return s.replaceFirst(RegExp(r'\\.0+\$'), '')
        .replaceFirst(RegExp(r'(\\.\\d*?)0+\$'), r'\\1');
  }

  @override
  Widget build(BuildContext context) {
    final unitList = _filteredUnitsForFamily(_family);

    return Scaffold(
      appBar: AppBar(title: const Text('Metric ↔ Imperial Converter')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _inputCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9\\.-]'))],
              decoration: const InputDecoration(labelText: 'Enter value'),
              onSubmitted: (_) => _convert(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _fromUnit,
              items: unitList.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
              onChanged: (v) => setState(() => _fromUnit = v),
              decoration: const InputDecoration(labelText: 'From Unit'),
            ),
            DropdownButtonFormField<String>(
              initialValue: _toUnit,
              items: unitList.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
              onChanged: (v) => setState(() => _toUnit = v),
              decoration: const InputDecoration(labelText: 'To Unit'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _convert, child: const Text('Convert')),
            const SizedBox(height: 20),
            Text(_result, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class UnitMeta {
  final String system;
  final double factorToBase;
  const UnitMeta({required this.system, required this.factorToBase});
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
