import 'package:flutter/material.dart';
import 'package:surveillance/global.dart';
import 'package:pie_chart/pie_chart.dart';

class GasDetailsPage extends StatelessWidget {
  const GasDetailsPage({super.key});

  Color getGasColor(String gasType) {
    switch (gasType) {
      case 'Methane':
        return Colors.red;
      case 'Propane':
        return Colors.orange;
      case 'Butane':
        return Colors.yellow;
      case 'Hydrogen':
        return Colors.green;
      case 'CO':
        return Colors.blue;
      case 'Alcohol':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails des Gaz'),
        backgroundColor: const Color.fromARGB(255, 57, 240, 63),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<List<Map<String, dynamic>>>(
        valueListenable: gasNotifier,
        builder: (context, gasDetails, _) {
          Map<String, double> dataMap = {};
          Map<String, Color> colorMap = {};

          for (var gas in gasDetails) {
            final name = gas['t'];
            final level = (gas['l'] as num).toDouble();
            dataMap[name] = level;
            colorMap[name] = getGasColor(name);
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Niveaux de Gaz Détectés',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: gasDetails.length,
                    itemBuilder: (context, index) {
                      final gas = gasDetails[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: getGasColor(gas['t']),
                            radius: 15,
                          ),
                          title: Text(gas['t']),
                          subtitle: Text('Niveau : ${gas['l']} %'),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Répartition des Gaz (Diagramme)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                gasDetails.isEmpty
                    ? const Center(child: Text('Aucune donnée de gaz disponible'))
                    : PieChart(
                        dataMap: dataMap,
                        colorList: colorMap.values.toList(),
                        chartType: ChartType.disc,
                        chartRadius: 150,
                        chartValuesOptions: const ChartValuesOptions(
                          showChartValuesInPercentage: true,
                          showChartValuesOutside: true,
                        ),
                        legendOptions: const LegendOptions(
                          showLegendsInRow: false,
                          legendPosition: LegendPosition.right,
                        ),
                      ),
              ],
            ),
          );
        },
      ),
    );
  }
}
