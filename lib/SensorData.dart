// Modèle pour les données des capteurs
class SensorData {
  final int id;
  final int gas;
  final String gasesJson;
  final int distance;
  final int intrusion;
  final String timestamp;

  SensorData({
    required this.id,
    required this.gas,
    required this.gasesJson,
    required this.distance,
    required this.intrusion,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'gas': gas,
      'gasesJson': gasesJson,
      'distance': distance,
      'intrusion': intrusion,
      'timestamp': timestamp,
    };
  }
}