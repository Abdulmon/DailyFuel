import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../services/event_service.dart';
import '../../models/event_model.dart';

class LocationEvent {
  final String id;
  final String title;
  final String description;
  final String organization;
  final DateTime date;
  final String location;
  final double latitude;
  final double longitude;
  final double distance; // in kilometers
  final int participants;
  final String category;
  final String imageUrl;

  LocationEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.organization,
    required this.date,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.distance,
    required this.participants,
    required this.category,
    required this.imageUrl,
  });
}

class LocationEventsScreen extends StatefulWidget {
  const LocationEventsScreen({Key? key}) : super(key: key);

  @override
  State<LocationEventsScreen> createState() => _LocationEventsScreenState();
}

class _LocationEventsScreenState extends State<LocationEventsScreen> {
  bool _isLoading = false;
  bool _locationPermissionGranted = false;
  Position? _currentPosition;
  String _selectedCategory = 'All';
  double _maxDistance = 50.0; // kilometers

  final List<String> _categories = [
    'All',
    'Tree Planting',
    'Beach Cleanup',
    'Recycling',
    'Education',
    'Conservation',
    'Community',
  ];

  List<EventModel> _allEvents = [];

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  Future<void> _checkLocationPermission() async {
    setState(() => _isLoading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location services are disabled. Please enable them to find nearby events.'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permission denied. Some features may be limited.'),
              backgroundColor: Colors.orange,
            ),
          );
          setState(() => _isLoading = false);
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permissions are permanently denied. Please enable them in settings.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }
      setState(() {
        _locationPermissionGranted = true;
      });
      _currentPosition = await Geolocator.getCurrentPosition();
      await _loadEvents();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error getting location: $e'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    try {
      final eventService = Provider.of<EventService>(context, listen: false);
      await eventService.loadEvents();
      setState(() {
        _allEvents = eventService.events;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  List<EventModel> get _filteredEvents {
    if (_currentPosition == null) return [];
    return _allEvents.where((event) {
      // Assume event has latitude/longitude in location string (for demo)
      // In real app, store lat/lng in Firestore and EventModel
      // Here, we skip events without lat/lng
      final latLngMatch = RegExp(r'@([\d.]+),([\d.\-]+)').firstMatch(event.location);
      double? eventLat, eventLng;
      if (latLngMatch != null) {
        eventLat = double.tryParse(latLngMatch.group(1)!);
        eventLng = double.tryParse(latLngMatch.group(2)!);
      }
      if (eventLat == null || eventLng == null) return false;
      final distance = Geolocator.distanceBetween(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        eventLat,
        eventLng,
      ) / 1000.0;
      final categoryMatch = _selectedCategory == 'All' || event.category.toString().toLowerCase().contains(_selectedCategory.toLowerCase());
      final distanceMatch = distance <= _maxDistance;
      return categoryMatch && distanceMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location-based Events'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : !_locationPermissionGranted
              ? const Center(child: Text('Location permission required to find nearby events.'))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DropdownButton<String>(
                        value: _selectedCategory,
                        items: _categories.map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat),
                        )).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedCategory = val!;
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: _filteredEvents.isEmpty
                          ? const Center(child: Text('No events found nearby.'))
                          : ListView.builder(
                              itemCount: _filteredEvents.length,
                              itemBuilder: (context, index) {
                                final event = _filteredEvents[index];
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: ListTile(
                                    leading: event.imageUrl.isNotEmpty
                                        ? Image.network(event.imageUrl, width: 60, fit: BoxFit.cover)
                                        : const Icon(Icons.event, size: 40),
                                    title: Text(event.name),
                                    subtitle: Text(event.location),
                                    trailing: Text('${event.date.month}/${event.date.day}'),
                                    onTap: () {
                                      // Navigate to event details
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
} 