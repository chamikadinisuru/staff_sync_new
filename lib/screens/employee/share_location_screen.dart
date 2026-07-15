import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ShareLocationScreen extends StatefulWidget {
  const ShareLocationScreen({Key? key}) : super(key: key);

  @override
  State<ShareLocationScreen> createState() => _ShareLocationScreenState();
}

class _ShareLocationScreenState extends State<ShareLocationScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentPosition;
  bool _isSharing = false;
  StreamSubscription<Position>? _positionStream;

  String userName = "Employee";
  String userRole = "Employee";

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _checkInitialLocation();
  }

  Future<void> _fetchUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      var doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          userName = doc['name'] ?? "Employee";
          userRole = doc['role'] ?? "Employee";
        });
      }
    }
  }

  Future<void> _checkInitialLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location services are disabled.')));
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permissions are denied')));
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permissions are permanently denied.')));
      return;
    }

    // මුලින්ම ඉන්න තැන හොයාගන්නවා
    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
    });
    _mapController.move(_currentPosition!, 15.0);
  }

  void _toggleSharing() {
    if (_isSharing) {
      _stopSharing();
    } else {
      _startSharing();
    }
  }

  void _startSharing() async {
    setState(() => _isSharing = true);
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Background එකේදිත් Location එක ගන්න Settings
    LocationSettings locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // මීටර් 10ක් ගියොත් විතරක් අප්ඩේට් වෙනවා (Data/Battery ඉතුරු වෙන්න)
    );

    _positionStream = Geolocator.getPositionStream(locationSettings: locationSettings).listen((Position position) {
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
      });
      _mapController.move(_currentPosition!, 16.0);

      // Firebase එකට Live Location එක යවනවා
      FirebaseFirestore.instance.collection('live_locations').doc(user.uid).set({
        'userId': user.uid,
        'name': userName,
        'role': userRole,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'isSharing': true,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    });
  }

  void _stopSharing() async {
    setState(() => _isSharing = false);
    _positionStream?.cancel();
    _positionStream = null;

    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Sharing නැවැත්තුවම Firebase එකේ isSharing ෆීල්ඩ් එක false කරනවා
      FirebaseFirestore.instance.collection('live_locations').doc(user.uid).update({
        'isSharing': false,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('Live Location Tracking', style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
        elevation: 1,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // 🔥 Free OpenStreetMap එක
          _currentPosition == null
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition!,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.staff_sync_new',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentPosition!,
                    width: 80,
                    height: 80,
                    child: const Column(
                      children: [
                        Icon(Icons.location_on, color: Colors.red, size: 40),
                        Text("You", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black, backgroundColor: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 🔥 Start/Stop Button එක යටින් පෙන්වන කෑල්ල
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        _isSharing ? Icons.gps_fixed : Icons.gps_not_fixed,
                        color: _isSharing ? Colors.green : Colors.grey,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isSharing ? "Location is LIVE" : "Location is OFF",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _isSharing ? Colors.green : (isDark ? Colors.white : Colors.black)),
                            ),
                            Text(
                              _isSharing ? "Admin can see your location on the map." : "Start sharing to let Admin track you.",
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isSharing ? Colors.redAccent : const Color(0xFF4A72FF),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _currentPosition == null ? null : _toggleSharing,
                      child: Text(
                        _isSharing ? "Stop Sharing" : "Start Live Tracking",
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}