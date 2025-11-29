/*import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Système de Sécurité',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[100],
        cardTheme: const CardTheme(
          elevation: 4,
          margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          bodyMedium: TextStyle(fontSize: 16, color: Colors.black54),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String gasStatus = 'Aucun Gaz Détecté';
  String presenceStatus = 'Aucune Présence';
  String intrusionStatus = 'Aucune Intrusion';
  FlutterLocalNotificationsPlugin notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool isConnected = false;

  // MQTT settings
  final String mqttServer = '192.168.11.139'; // Your computer's IP
  final int mqttPort = 1883;
  final String mqttClientId = 'Flutter_Sensor_Client_123'; // Unique ID
  final String mqttTopic = 'sensors/data';
  MqttServerClient? mqttClient;

  @override
  void initState() {
    super.initState();
    initializeNotifications();
    connectMqtt();
  }

  void initializeNotifications() async {
    const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
    await notificationsPlugin.initialize(initializationSettings);
    print('Notifications initialized');
  }

  void showNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'security_channel',
      'Alertes de Sécurité',
      channelDescription: 'Notifications pour le système de sécurité',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );
    const notificationDetails = NotificationDetails(android: androidDetails);
    await notificationsPlugin.show(0, title, body, notificationDetails);
    print('Notification shown: $title - $body');
  }

  void connectMqtt() async {
    if (mqttClient != null && mqttClient!.connectionStatus?.state == MqttConnectionState.connected) {
      print('MQTT already connected');
      return;
    }

    mqttClient = MqttServerClient(mqttServer, mqttClientId);
    mqttClient!.port = mqttPort;
    mqttClient!.logging(on: true); // Enable MQTT logging
    mqttClient!.keepAlivePeriod = 60; // Prevent disconnection

    mqttClient!.onConnected = () {
      setState(() {
        isConnected = true;
      });
      print('MQTT connected');
      mqttClient!.subscribe(mqttTopic, MqttQos.atMostOnce);
      print('Subscribed to topic: $mqttTopic');
    };

    mqttClient!.onDisconnected = () {
      setState(() {
        isConnected = false;
      });
      print('MQTT disconnected');
      // Attempt to reconnect after 5 seconds
      Future.delayed(const Duration(seconds: 5), connectMqtt);
    };

    mqttClient!.onSubscribed = (String topic) {
      print('Subscription confirmed for topic: $topic');
    };

    try {
      print('Attempting MQTT connection to $mqttServer:$mqttPort');
      await mqttClient!.connect();
      print('MQTT connection attempt completed');

      // Subscribe to updates after connection
      mqttClient!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> c) {
        final MqttPublishMessage message = c[0].payload as MqttPublishMessage;
        final payload = MqttPublishPayload.bytesToStringAsString(message.payload.message);
        print("fffffffffffffffffffffffffffffffffff");
        print('Received MQTT payload: $payload on topic: ${c[0].topic}');
                print("fffffffffffffffffffffffffffffffffff");
        try {
          final data = jsonDecode(payload);
          print('Parsed JSON: $data');

          setState(() {
            // Gas sensor
            gasStatus = (data['gas'] == 1) ? 'Gaz Détecté !' : 'Aucun Gaz Détecté';
            if (data['gas'] == 1) {
              showNotification('Alerte Gaz', 'Gaz détecté dans la zone !');
            }

            // Presence sensor
            final distance = data['distance'] is int ? data['distance'] : -1;
            presenceStatus = (distance > 0) ? 'Présence Détectée : $distance cm' : 'Aucune Présence';
            if (distance > 0 && distance <= 50) {
              showNotification('Alerte Présence', 'Présence proche détectée !');
            }

            // Intrusion sensor
            intrusionStatus = (data['intrusion'] == 1) ? 'Intrusion Détectée !' : 'Aucune Intrusion';
            if (data['intrusion'] == 1) {
              showNotification('Alerte Intrusion', 'Intrusion détectée !');
            }
          });
        } catch (e) {
          print('Erreur lors du décodage JSON : $e');
        }
      });
    } catch (e) {
      print('Erreur de connexion MQTT : $e');
      setState(() {
        isConnected = false;
      });
      // Attempt to reconnect after 5 seconds
      Future.delayed(const Duration(seconds: 5), connectMqtt);
    }
  }

  @override
  void dispose() {
    mqttClient?.disconnect();
    print('MQTT client disconnected');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de Bord Sécurité'),
        centerTitle: true,
        actions: [
          Icon(
            isConnected ? Icons.wifi : Icons.wifi_off,
            color: isConnected ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 16),
            _buildSensorCard(
              title: 'Capteur de Gaz (MQ4)',
              status: gasStatus,
              icon: Icons.warning,
              iconColor: Colors.yellow[800]!,
              backgroundColor: gasStatus.contains('Détecté') ? Colors.yellow[100]! : Colors.white,
            ),
            _buildSensorCard(
              title: 'Capteur de Présence',
              status: presenceStatus,
              icon: Icons.person,
              iconColor: Colors.blue[800]!,
              backgroundColor: presenceStatus.contains('Détectée') ? Colors.blue[100]! : Colors.white,
            ),
            _buildSensorCard(
              title: 'Capteur d\'Intrusion',
              status: intrusionStatus,
              icon: Icons.security,
              iconColor: Colors.red[800]!,
              backgroundColor: intrusionStatus.contains('Détectée') ? Colors.red[100]! : Colors.white,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: connectMqtt,
        child: const Icon(Icons.refresh),
        tooltip: 'Reconnecter MQTT',
      ),
    );
  }

  Widget _buildSensorCard({
    required String title,
    required String status,
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
  }) {
    return Card(
      color: backgroundColor,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 40, color: iconColor),
        title: Text(title, style: Theme.of(context).textTheme.headlineSmall),
        subtitle: Text(status, style: Theme.of(context).textTheme.bodyMedium),
      ),
    );
  }
}*/
import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'dart:math';

import 'package:surveillance/GasDetailsPage.dart';
import 'package:surveillance/global.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Système de Sécurité',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[100],
        cardTheme: const CardTheme(
          elevation: 4,
          margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          bodyMedium: TextStyle(fontSize: 16, color: Colors.black54),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String gasStatus = 'Aucun Gaz Détecté';
  String presenceStatus = 'Aucune Présence';
  String intrusionStatus = 'Aucune Intrusion';
  List<Map<String, dynamic>> gasDetails = [];
  FlutterLocalNotificationsPlugin notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool isConnected = false;
  Database? database;

  // MQTT settings
  final String mqttServer = '192.168.11.161';
  final int mqttPort = 1883;
  final String mqttClientId = 'Flutter_Sensor_Client_' + Random().nextInt(10000).toString();
  final String mqttTopic = 'sensors/data';
  MqttServerClient? mqttClient;

  @override
  void initState() {
    super.initState();
    initializeNotifications();
    initDatabase();
    connectMqtt();
  }

  // Initialisation de SQLite
  Future<void> initDatabase() async {
    database = await openDatabase(
      join(await getDatabasesPath(), 'sensor_data.db'),
      onCreate: (db, version) {
        return db.execute(
          '''
          CREATE TABLE sensor_data(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            gas INTEGER,
            gasesJson TEXT,
            distance INTEGER,
            intrusion INTEGER,
            timestamp TEXT
          )
          '''
        );
      },
      version: 1,
    );
    print('Database initialized');
  }

  // Enregistrer les données dans SQLite
  Future<void> saveSensorData(int gas, String gasesJson, int distance, int intrusion) async {
    if (database == null) {
      print('Erreur : database non initialisée');
      return;
    }
    await database!.insert(
      'sensor_data',
      {
        'gas': gas,
        'gasesJson': gasesJson,
        'distance': distance,
        'intrusion': intrusion,
        'timestamp': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    print('Sensor data saved to SQLite');
  }

  void initializeNotifications() async {
    const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
    await notificationsPlugin.initialize(initializationSettings);
    print('Notifications initialized');
  }

  void showNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'security_channel',
      'Alertes de Sécurité',
      channelDescription: 'Notifications pour le système de sécurité',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );
    const notificationDetails = NotificationDetails(android: androidDetails);
    await notificationsPlugin.show(0, title, body, notificationDetails);
    print('Notification shown: $title - $body');
  }

  void connectMqtt() async {
    if (mqttClient != null && mqttClient!.connectionStatus?.state == MqttConnectionState.connected) {
      print('MQTT already connected');
      return;
    }

    mqttClient = MqttServerClient(mqttServer, mqttClientId);
    mqttClient!.port = mqttPort;
    mqttClient!.logging(on: true);
    mqttClient!.keepAlivePeriod = 60;

    mqttClient!.onConnected = () {
      setState(() {
        isConnected = true;
      });
      print('MQTT connected');
      mqttClient!.subscribe(mqttTopic, MqttQos.atLeastOnce); // Changé à QoS 1 pour fiabilité
      print('Subscribed to topic: $mqttTopic');
    };

    mqttClient!.onDisconnected = () {
      setState(() {
        isConnected = false;
      });
      print('MQTT disconnected');
      Future.delayed(const Duration(seconds: 5), connectMqtt);
    };

    mqttClient!.onSubscribed = (String topic) {
      print('Subscription confirmed for topic: $topic');
    };

    try {
      print('Attempting MQTT connection to $mqttServer:$mqttPort');
      await mqttClient!.connect();
      print('MQTT connection attempt completed');

      mqttClient!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> c) {
        final MqttPublishMessage message = c[0].payload as MqttPublishMessage;
        final payload = MqttPublishPayload.bytesToStringAsString(message.payload.message);
        print('Received MQTT payload: $payload on topic: ${c[0].topic}');
        try {
          final data = jsonDecode(payload);
          print('Parsed JSON: $data');

          setState(() {
            // Gas sensor
            gasStatus = (data['g'] == 1) ? 'Gaz Détecté !' : 'Aucun Gaz Détecté';
            gasDetails = List<Map<String, dynamic>>.from(data['gs'] ?? []);
            gasNotifier.value = List<Map<String, dynamic>>.from(data['gs'] ?? []);

            print('Gas details updated: $gasDetails'); // Log pour débogage
            if (data['g'] == 1) {
              showNotification('Alerte Gaz', 'Gaz détecté dans la zone !');
            }

            // Presence sensor
            final distance = data['d'] is int ? data['d'] : -1;
            presenceStatus = (distance > 0) ? 'Présence Détectée : $distance cm' : 'Aucune Présence';
            if (distance > 0 && distance <= 10) {
              showNotification('Alerte Présence', 'Présence proche détectée !');
            }

            // Intrusion sensor
            intrusionStatus = (data['i'] == 1) ? 'Intrusion Détectée !' : 'Aucune Intrusion';
            if (data['i'] == 1) {
              showNotification('Alerte Intrusion', 'Intrusion détectée !');
            }
          });

          // Enregistrer dans SQLite
          saveSensorData(
            data['g'] ?? 0,
            jsonEncode(data['gs'] ?? []),
            data['d'] ?? -1,
            data['i'] ?? 0,
          );
        } catch (e) {
          print('Erreur lors du décodage JSON : $e');
        }
      });
    } catch (e) {
      print('Erreur de connexion MQTT : $e');
      setState(() {
        isConnected = false;
      });
      Future.delayed(const Duration(seconds: 5), connectMqtt);
    }
  }

  @override
  void dispose() {
    mqttClient?.disconnect();
    database?.close();
    print('MQTT client and database disconnected');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de Bord Sécurité'),
        backgroundColor: const Color.fromARGB(255, 57, 240, 63),
        centerTitle: true,
        actions: [
          Icon(
            isConnected ? Icons.wifi : Icons.wifi_off,
            color: isConnected ? Colors.white : Colors.red,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 16),
            _buildSensorCard(
              title: 'Capteur de Gaz (MQ4)',
              status: gasStatus,
              icon: Icons.warning,
              iconColor: Colors.yellow[800]!,
              backgroundColor: gasStatus.contains('Détecté') ? Colors.yellow[100]! : Colors.white,
              onTap: () {
                print('Navigating to GasDetailsPage with data: $gasDetails'); // Log pour débogage
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GasDetailsPage(),
                  ),
                );
              },
            ),
            _buildSensorCard(
              title: 'Capteur de Présence',
              status: presenceStatus,
              icon: Icons.person,
              iconColor: Colors.blue[800]!,
              backgroundColor: presenceStatus.contains('Détectée') ? Colors.blue[100]! : Colors.white,
            ),
            _buildSensorCard(
              title: 'Capteur d\'Intrusion',
              status: intrusionStatus,
              icon: Icons.security,
              iconColor: Colors.red[800]!,
              backgroundColor: intrusionStatus.contains('Détectée') ? Colors.red[100]! : Colors.white,
            ),
          ],
        ),
      ),
     /* floatingActionButton: FloatingActionButton(
        onPressed: connectMqtt,
        child: const Icon(Icons.refresh),
        tooltip: 'Reconnecter MQTT',
      ),*/
    );
  }

  Widget _buildSensorCard({
    required String title,
    required String status,
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    VoidCallback? onTap,
  }) {
    return Card(
      color: backgroundColor,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, size: 40, color: iconColor),
        title: Text(title),
        subtitle: Text(status),
        onTap: onTap,
      ),
    );
  }
}