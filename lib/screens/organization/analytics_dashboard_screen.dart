import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/organization_service.dart';
import '../../models/organization_model.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';

class AnalyticsData {
  final int totalEvents;
  final int totalChallenges;
  final int totalParticipants;
  final int totalPointsAwarded;
  final double averageEventRating;
  final List<MonthlyData> monthlyData;
  final List<TopEvent> topEvents;
  final List<EngagementMetric> engagementMetrics;

  AnalyticsData({
    required this.totalEvents,
    required this.totalChallenges,
    required this.totalParticipants,
    required this.totalPointsAwarded,
    required this.averageEventRating,
    required this.monthlyData,
    required this.topEvents,
    required this.engagementMetrics,
  });
}

class MonthlyData {
  final String month;
  final int events;
  final int participants;
  final int points;

  MonthlyData({
    required this.month,
    required this.events,
    required this.participants,
    required this.points,
  });
}

class TopEvent {
  final String name;
  final int participants;
  final double rating;
  final String date;

  TopEvent({
    required this.name,
    required this.participants,
    required this.rating,
    required this.date,
  });
}

class EngagementMetric {
  final String metric;
  final double value;
  final double change;
  final bool isPositive;

  EngagementMetric({
    required this.metric,
    required this.value,
    required this.change,
    required this.isPositive,
  });
}

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  String _selectedPeriod = 'Last 30 Days';
  bool _isLoading = false;
  String? _error;

  // Live analytics data
  int _totalEvents = 0;
  int _totalChallenges = 0;
  int _totalParticipants = 0;
  int _totalPointsAwarded = 0;
  double _averageEventRating = 0.0;

  final List<String> _periods = [
    'Last 7 Days',
    'Last 30 Days',
    'Last 3 Months',
    'Last 6 Months',
    'Last Year',
  ];

  List<OrganizationAnalyticsModel> _analytics = [];

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final orgService = Provider.of<OrganizationService>(context, listen: false);
      final user = Provider.of<AuthService>(context, listen: false).currentUser;
      if (user == null) throw Exception('Not authenticated');
      await orgService.loadOrganizationAnalytics(user.id);
      setState(() {
        _analytics = orgService.analytics;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  List<OrganizationAnalyticsModel> get _selectedPeriodAnalytics {
    // For demo, just return all analytics (last 30 days)
    return _analytics;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (period) {
              setState(() {
                _selectedPeriod = period;
                _loadAnalyticsData();
              });
            },
            itemBuilder: (context) => _periods.map((period) {
              return PopupMenuItem(
                value: period,
                child: Text(period),
              );
            }).toList(),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_selectedPeriod),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Error: $_error', style: TextStyle(color: Colors.red)))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Summary', style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          _buildMetricCard('Total Events', _analytics.isNotEmpty ? _analytics.first.totalEvents.toString() : '-', Icons.event),
                          _buildMetricCard('Total Participants', _analytics.isNotEmpty ? _analytics.first.totalParticipants.toString() : '-', Icons.people),
                          _buildMetricCard('Content Views', _analytics.isNotEmpty ? _analytics.first.totalContentViews.toString() : '-', Icons.visibility),
                          _buildMetricCard('Avg. Event Rating', _analytics.isNotEmpty ? _analytics.first.averageEventRating.toStringAsFixed(2) : '-', Icons.star),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildEngagementMetrics(),
                      const SizedBox(height: 24),
                      _buildMonthlyChart(),
                      const SizedBox(height: 24),
                      _buildTopEvents(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon) {
    return Card(
      elevation: 2,
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: Colors.green),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }

  Widget _buildEngagementMetrics() {
    if (_analytics.isEmpty) {
      return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No engagement data.')));
    }
    final a = _analytics.first;
    final engagementMetrics = [
      {'label': 'Event Participation Rate', 'value': a.totalParticipants > 0 && a.totalEvents > 0 ? (a.totalParticipants / a.totalEvents * 100).toStringAsFixed(1) + '%' : '-'},
      {'label': 'Content Like Rate', 'value': a.totalContentViews > 0 ? (a.totalContentLikes / a.totalContentViews * 100).toStringAsFixed(1) + '%' : '-'},
      {'label': 'Avg. Content Rating', 'value': a.averageContentRating.toStringAsFixed(2)},
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Engagement Metrics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...engagementMetrics.map((m) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text(m['label']!), Text(m['value']!)],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyChart() {
    if (_selectedPeriodAnalytics.isEmpty) {
      return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No monthly data.')));
    }
    // For demo, plot totalEvents and totalParticipants by date
    final spotsEvents = <FlSpot>[];
    final spotsParticipants = <FlSpot>[];
    final analyticsSorted = List<OrganizationAnalyticsModel>.from(_selectedPeriodAnalytics)
      ..sort((a, b) => a.date.compareTo(b.date));
    for (int i = 0; i < analyticsSorted.length; i++) {
      spotsEvents.add(FlSpot(i.toDouble(), analyticsSorted[i].totalEvents.toDouble()));
      spotsParticipants.add(FlSpot(i.toDouble(), analyticsSorted[i].totalParticipants.toDouble()));
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Monthly Analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: true),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < analyticsSorted.length) {
                          final date = analyticsSorted[idx].date;
                          return Text('${date.month}/${date.day}', style: const TextStyle(fontSize: 10));
                        }
                        return const Text('');
                      }),
                    ),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spotsEvents,
                      isCurved: true,
                      color: Colors.blue,
                      barWidth: 3,
                      dotData: FlDotData(show: true),
                    ),
                    LineChartBarData(
                      spots: spotsParticipants,
                      isCurved: true,
                      color: Colors.green,
                      barWidth: 3,
                      dotData: FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                Icon(Icons.circle, color: Colors.blue, size: 10),
                SizedBox(width: 4),
                Text('Events'),
                SizedBox(width: 16),
                Icon(Icons.circle, color: Colors.green, size: 10),
                SizedBox(width: 4),
                Text('Participants'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopEvents() {
    if (_analytics.isEmpty) {
      return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No top events data.')));
    }
    final a = _analytics.first;
    final topEvents = a.topPerformingEvents;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Top Events', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...topEvents.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(e['name'] ?? '')), 
                  Text('${e['participants'] ?? 0} participants'),
                  if (e['rating'] != null) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.star, size: 14, color: Colors.amber),
                    Text('${e['rating']}'),
                  ]
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
} 
