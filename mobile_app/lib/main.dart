import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'prediction_page.dart';
import 'chatbot_widget.dart';

void main() => runApp(const CyberIntelApp());

const Color backgroundColor = Color(0xFFF5F7FB);
const Color cardColor = Color(0xFFFFFFFF);
const Color primaryColor = Color(0xFF183B66);
const Color secondaryText = Color(0xFF64748B);

const String baseUrl = 'http://127.0.0.1:8000';

String formatNumber(int number) {
  return number.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]},',
  );
}

Future<Map<String, dynamic>> fetchStats() async {
  final response = await http
      .get(Uri.parse('$baseUrl/api/stats'))
      .timeout(const Duration(seconds: 15));

  if (response.statusCode != 200) {
    throw Exception('Unable to load statistics');
  }

  return jsonDecode(response.body) as Map<String, dynamic>;
}

Future<List<dynamic>> fetchAlerts() async {
  final response = await http
      .get(Uri.parse('$baseUrl/api/alerts?limit=10'))
      .timeout(const Duration(seconds: 15));

  if (response.statusCode != 200) {
    throw Exception('Unable to load alerts');
  }

  final data = jsonDecode(response.body) as Map<String, dynamic>;
  return data['alerts'] as List<dynamic>;
}

class CyberIntelApp extends StatelessWidget {
  const CyberIntelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CyberIntel',
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: primaryColor,
        ),
        useMaterial3: true,
      ),
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  final List<Widget> pages = const [
    DashboardPage(),
    AlertsPage(),
    AnalyticsPage(),
    PredictionPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const CyberIntelChatButton(),
      body: SafeArea(child: pages[selectedIndex]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE5EDF7),
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alerts',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_outlined),
            selectedIcon: Icon(Icons.psychology),
            label: 'Predict',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> statsFuture;

  @override
  void initState() {
    super.initState();
    statsFuture = fetchStats();
  }

  void refresh() {
    setState(() {
      statsFuture = fetchStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: statsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }

        if (snapshot.hasError) {
          return ErrorView(onRetry: refresh);
        }

        final data = snapshot.data!;
        final total = (data['total_alerts'] as num).toInt();
        final priorities =
            data['priority_distribution'] as List<dynamic>;
        final attacks =
            data['attack_distribution'] as List<dynamic>;

        int priorityCount(String name) {
          for (final item in priorities) {
            if (item['priority'].toString().toLowerCase() ==
                name.toLowerCase()) {
              return (item['count'] as num).toInt();
            }
          }
          return 0;
        }

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  AppHeader(onRefresh: refresh),
                  const SizedBox(height: 30),
                  const Text(
                    'Security Overview',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Monitor network threats and security alerts.',
                    style: TextStyle(color: secondaryText),
                  ),
                  const SizedBox(height: 20),
                  const StatusBanner(),


                  const SizedBox(height: 22),
                  const SectionTitle('Threat Statistics'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: 'Total Alerts',
                          value: formatNumber(total),
                          icon: Icons.notifications_active_outlined,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          title: 'Critical Alerts',
                          value: formatNumber(priorityCount('Critical')),
                          icon: Icons.warning_amber_rounded,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: 'High Priority',
                          value: formatNumber(priorityCount('High')),
                          icon: Icons.priority_high,
                          color: Colors.orangeAccent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          title: 'Attack Types',
                          value: attacks.length.toString(),
                          icon: Icons.security,
                          color: const Color(0xFF0F8B9A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const SectionTitle('Attack Distribution'),
                  const SizedBox(height: 15),
                  ...attacks.take(6).map((item) {
                    final count = (item['count'] as num).toInt();
                    final percentage =
                        total == 0 ? 0.0 : count / total;
                    final name = item['attack_type'].toString();

                    return AttackBar(
                      name: name,
                      percentage:
                          '${(percentage * 100).toStringAsFixed(1)}%',
                      value: percentage.clamp(0.0, 1.0).toDouble(),
                      color: name.toLowerCase() == 'benign'
                          ? Colors.green
                          : Colors.redAccent,
                    );
                  }),
                  const SizedBox(height: 15),
                  const Text(
                    'Source: Project database through FastAPI',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  late Future<List<dynamic>> alertsFuture;

  @override
  void initState() {
    super.initState();
    alertsFuture = fetchAlerts();
  }

  void refresh() {
    setState(() {
      alertsFuture = fetchAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: alertsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }

        if (snapshot.hasError) {
          return ErrorView(onRetry: refresh);
        }

        final alerts = snapshot.data!;

        return RefreshIndicator(
          onRefresh: () async => refresh(),
          color: primaryColor,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppHeader(onRefresh: refresh),
              const SizedBox(height: 28),
              const SectionTitle('Security Alerts'),
              const SizedBox(height: 6),
              const Text(
                'Latest alerts from the project database',
                style: TextStyle(color: secondaryText),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.circle,
                    color: Colors.green,
                    size: 10,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${alerts.length} alerts loaded from API',
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              if (alerts.isEmpty)
                const Text('No alerts found.')
              else
                ...alerts.map(
                  (alert) => AlertCard(alert: alert),
                ),
            ],
          ),
        );
      },
    );
  }
}

class AlertCard extends StatelessWidget {
  final Map<String, dynamic> alert;

  const AlertCard({super.key, required this.alert});

  @override
  Widget build(BuildContext context) {
    final priority = alert['priority']?.toString() ?? 'Unknown';
    final isCritical = priority.toLowerCase() == 'critical';
    final color = isCritical
        ? Colors.redAccent
        : priority.toLowerCase() == 'high'
            ? Colors.orangeAccent
            : Colors.blueAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  alert['attack_type']?.toString() ?? 'Unknown Attack',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                priority.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Alert ID: ${alert['alert_id'] ?? 'N/A'}',
            style: const TextStyle(
              color: secondaryText,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _AlertInfo(
                  label: 'Threat Score',
                  value: '${alert['threat_score'] ?? 'N/A'}',
                ),
              ),
              Expanded(
                child: _AlertInfo(
                  label: 'Confidence',
                  value: '${alert['confidence_percent'] ?? 'N/A'}%',
                ),
              ),
              Expanded(
                child: _AlertInfo(
                  label: 'Reliability',
                  value: '${alert['reliability_percent'] ?? 'N/A'}%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Status: ${alert['status'] ?? 'N/A'}',
            style: const TextStyle(
              color: secondaryText,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Evidence: ${alert['evidence_status'] ?? 'N/A'}',
            style: const TextStyle(
              color: secondaryText,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Recommended Action: ${alert['recommended_action'] ?? 'N/A'}',
            style: const TextStyle(
              fontSize: 12,
              color: const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Time: ${alert['timestamp'] ?? 'N/A'}',
            style: const TextStyle(
              fontSize: 10,
              color: secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertInfo extends StatelessWidget {
  final String label;
  final String value;

  const _AlertInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: secondaryText,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  late Future<Map<String, dynamic>> analyticsFuture;

  @override
  void initState() {
    super.initState();
    analyticsFuture = fetchStats();
  }

  void refresh() {
    setState(() {
      analyticsFuture = fetchStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: analyticsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }

        if (snapshot.hasError) {
          return ErrorView(onRetry: refresh);
        }

        final data = snapshot.data!;
        final total = (data['total_alerts'] as num).toInt();
        final attacks =
            data['attack_distribution'] as List<dynamic>;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppHeader(onRefresh: refresh),
            const SizedBox(height: 28),
            const SectionTitle('Threat Analytics'),
            const SizedBox(height: 6),
            const Text(
              'Attack patterns from the project database',
              style: TextStyle(color: secondaryText),
            ),
            const SizedBox(height: 22),
            StatCard(
              title: 'Total Analyzed Alerts',
              value: formatNumber(total),
              icon: Icons.analytics_outlined,
              color: primaryColor,
            ),
            const SizedBox(height: 25),
            const SectionTitle('Attack-wise Analysis'),
            const SizedBox(height: 16),
            ...attacks.map((item) {
              final count = (item['count'] as num).toInt();
              final percentage =
                  total == 0 ? 0.0 : count / total;
              final name = item['attack_type'].toString();

              return AttackBar(
                name: name,
                percentage:
                    '${(percentage * 100).toStringAsFixed(2)}% ($count)',
                value: percentage.clamp(0.0, 1.0).toDouble(),
                color: name.toLowerCase() == 'benign'
                    ? Colors.green
                    : Colors.redAccent,
              );
            }),
          ],
        );
      },
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool isCheckingConnection = false;
  bool? backendConnected;
  String connectionMessage = 'Connection has not been tested yet.';
  DateTime? lastChecked;

  Future<void> testBackendConnection() async {
    setState(() {
      isCheckingConnection = true;
      connectionMessage = 'Checking FastAPI backend...';
    });

    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          backendConnected = true;
          connectionMessage = 'Backend is responding successfully.';
          lastChecked = DateTime.now();
          isCheckingConnection = false;
        });
      } else {
        setState(() {
          backendConnected = false;
          connectionMessage =
              'Backend returned status code ${response.statusCode}.';
          lastChecked = DateTime.now();
          isCheckingConnection = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        backendConnected = false;
        connectionMessage =
            'Could not reach the backend. Check that FastAPI is running.';
        lastChecked = DateTime.now();
        isCheckingConnection = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = backendConnected == true
        ? Colors.greenAccent
        : backendConnected == false
            ? Colors.redAccent
            : secondaryText;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 8),
        const Text(
          'Settings',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Manage connection details and view platform information.',
          style: TextStyle(color: secondaryText),
        ),
        const SizedBox(height: 24),

        _SettingsSection(
          title: 'Backend Connection',
          subtitle: 'FastAPI service status',
          icon: Icons.cloud_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.circle, size: 10, color: statusColor),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      backendConnected == true
                          ? 'Connected'
                          : backendConnected == false
                              ? 'Disconnected'
                              : 'Not checked',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (isCheckingConnection)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: primaryColor,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Backend URL',
                style: TextStyle(color: secondaryText, fontSize: 11),
              ),
              const SizedBox(height: 4),
              SelectableText(
                baseUrl,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              Text(
                connectionMessage,
                style: const TextStyle(color: secondaryText, fontSize: 11),
              ),
              if (lastChecked != null) ...[
                const SizedBox(height: 5),
                Text(
                  'Last checked: ${lastChecked!.toLocal().toString().substring(0, 19)}',
                  style: const TextStyle(color: secondaryText, fontSize: 10),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      isCheckingConnection ? null : testBackendConnection,
                  icon: const Icon(Icons.wifi_tethering, size: 18),
                  label: const Text('Test Connection'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const _SettingsSection(
          title: 'AI Model Information',
          subtitle: 'Model configuration used by CyberIntel',
          icon: Icons.psychology_outlined,
          child: Column(
            children: [
              _SettingsInfoRow(label: 'Selected model', value: 'XGBoost Classifier'),
              _SettingsInfoRow(label: 'Input features', value: '71'),
              _SettingsInfoRow(label: 'Output classes', value: '15'),
              _SettingsInfoRow(label: 'Analysis type', value: 'CSV-based traffic classification'),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const _SettingsSection(
          title: 'About CyberIntel',
          subtitle: 'Project information',
          icon: Icons.shield_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI-Based Cyber Threat Intelligence Platform for Automated Cyber Attack Prediction and Threat',
                style: TextStyle(fontWeight: FontWeight.w600, height: 1.4),
              ),
              SizedBox(height: 12),
              _SettingsInfoRow(label: 'Application', value: 'CyberIntel'),
              _SettingsInfoRow(label: 'Platform', value: 'Flutter Android app'),
              _SettingsInfoRow(label: 'Backend', value: 'FastAPI'),
              _SettingsInfoRow(label: 'Machine learning', value: 'XGBoost'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Center(
          child: Text(
            'CyberIntel • Threat Intelligence Platform',
            textAlign: TextAlign.center,
            style: TextStyle(color: secondaryText, fontSize: 11),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  const _SettingsSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: primaryColor, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: secondaryText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _SettingsInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _SettingsInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: secondaryText, fontSize: 11),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class AppHeader extends StatelessWidget {
  final VoidCallback onRefresh;

  const AppHeader({super.key, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.shield_outlined,
            color: primaryColor,
            size: 28,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CyberIntel',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Threat Intelligence Platform',
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
        ),
      ],
    );
  }
}

class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7EF),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.green.withValues(alpha: 0.25),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.circle, color: Colors.green, size: 11),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Backend Connected',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            'LIVE API',
            style: TextStyle(
              color: Colors.green,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 15),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: secondaryText,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class AttackBar extends StatelessWidget {
  final String name;
  final String percentage;
  final double value;
  final Color color;

  const AttackBar({
    super.key,
    required this.name,
    required this.percentage,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Text(
                percentage,
                style: const TextStyle(
                  color: secondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: const Color(0xFFE8EEF5),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const ErrorView({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off,
              color: Colors.redAccent,
              size: 48,
            ),
            const SizedBox(height: 15),
            const Text(
              'Unable to connect to backend',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check that FastAPI is running and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(color: secondaryText),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class SimplePage extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String message;

  const SimplePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: const TextStyle(color: secondaryText),
          ),
          const SizedBox(height: 35),
          Center(
            child: Column(
              children: [
                Icon(icon, size: 65, color: primaryColor),
                const SizedBox(height: 18),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: secondaryText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
