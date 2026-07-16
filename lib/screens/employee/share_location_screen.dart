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

  // 🔥 Physical ෆෝන් එකට ගැලපෙන්න හැදූ අලුත් Location Check එක
  Future<void> _checkInitialLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. GPS On කරලද බලනවා
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please turn on your Location (GPS)')));
      // GPS off නම් කොළඹ Default පෙන්වනවා Loading එකේ හිරවෙන්නේ නැති වෙන්න
      setState(() => _currentPosition = const LatLng(6.9271, 79.8612));
      return;
    }

    // 2. Permissions තියෙනවද බලනවා
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permissions are denied')));
        setState(() => _currentPosition = const LatLng(6.9271, 79.8612));
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permissions are permanently denied.')));
      setState(() => _currentPosition = const LatLng(6.9271, 79.8612));
      return;
    }

    // 🔥 3. මුලින්ම Last Known Location එක ගන්නවා (මේක තත්පරෙන් එනවා, Map එක Load වෙනවා)
    Position? lastKnownPosition = await Geolocator.getLastKnownPosition();
    if (lastKnownPosition != null && mounted) {
      setState(() {
        _currentPosition = LatLng(lastKnownPosition.latitude, lastKnownPosition.longitude);
      });
      _mapController.move(_currentPosition!, 15.0);
    }

    // 🔥 4. දැන් හරියටම ඉන්න තැන හොයනවා (උපරිම තත්පර 5ක් බලනවා, නැත්නම් හිරවෙන්නේ නෑ)
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5), // තත්පර 5ක් බලලා අතාරිනවා
      );
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
        });
        _mapController.move(_currentPosition!, 15.0);
      }
    } catch (e) {
      // Current Position එක ගන්න බැරි වුණොත් (ගෙවල් ඇතුලේ GPS සිග්නල් මදි නම්)
      // කලින් ගත්ත Last Known එක හරි Default එක හරි තියෙන නිසා අවුලක් නෑ.
      if (_currentPosition == null && mounted) {
        setState(() => _currentPosition = const LatLng(6.9271, 79.8612)); // Colombo
      }
    }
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

    LocationSettings locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // මීටර් 5ක් ගියොත් අප්ඩේට් වෙනවා
    );

    _positionStream = Geolocator.getPositionStream(locationSettings: locationSettings).listen((Position position) {
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
        });
        _mapController.move(_currentPosition!, 16.0);
      }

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