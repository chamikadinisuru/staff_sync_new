import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AdminLiveTrackScreen extends StatefulWidget {
  const AdminLiveTrackScreen({Key? key}) : super(key: key);

  @override
  State<AdminLiveTrackScreen> createState() => _AdminLiveTrackScreenState();
}

class _AdminLiveTrackScreenState extends State<AdminLiveTrackScreen> {
  final MapController _mapController = MapController();
  // 🌍 ආරම්භක සිතියම පෙන්වන්නේ ලංකාව මැදින් (ඔයාට ඕනේ නම් මේක වෙනස් කරන්න පුළුවන්)
  final LatLng _centerLocation = const LatLng(7.8731, 80.7718);

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Live Staff Tracking', style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
        elevation: 1,
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 🔥 isSharing == true අයව විතරක් අරගන්නවා
        stream: FirebaseFirestore.instance.collection('live_locations').where('isSharing', isEqualTo: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_off, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  const Text("No staff currently sharing location", style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }

          List<Marker> markers = [];
          List<Widget> staffList = [];

          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            double lat = data['latitude'] ?? 0.0;
            double lng = data['longitude'] ?? 0.0;
            String name = data['name'] ?? 'Unknown';
            String role = data['role'] ?? 'Staff';
            Timestamp? lastUpdated = data['lastUpdated'] as Timestamp?;
            String timeStr = lastUpdated != null ? DateFormat('hh:mm a').format(lastUpdated.toDate()) : '--:--';

            LatLng position = LatLng(lat, lng);

            // 📍 සිතියමේ පෙන්වන Marker එක
            markers.add(
              Marker(
                point: position,
                width: 100,
                height: 80,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.redAccent)),
                      child: Text(name.split(" ")[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.black)),
                    ),
                    const Icon(Icons.location_on, color: Colors.redAccent, size: 36),
                  ],
                ),
              ),
            );

            // 📝 යටින් පෙන්වන ලිස්ට් එකට දාන Tile එක
            staffList.add(
              ListTile(
                leading: CircleAvatar(backgroundColor: Colors.blueAccent.withOpacity(0.2), child: const Icon(Icons.person, color: Colors.blueAccent)),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('$role • Last seen at $timeStr'),
                trailing: IconButton(
                  icon: const Icon(Icons.my_location, color: Colors.green),
                  onPressed: () {
                    _mapController.move(position, 16.0); // 🚀 බට්න් එක එබුවම Map එක එයාව හොයාගෙන යනවා!
                  },
                ),
              ),
            );
          }

          return Stack(
            children: [
              // 🗺️ Map එක
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _centerLocation,
                  initialZoom: 7.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.staff_sync_new',
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),

              // 📋 යටින් පෙන්වන Staff List එක
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))],
                  ),
                  child: Column(
                    children: [
                      Container(margin: const EdgeInsets.only(top: 10, bottom: 5), height: 4, width: 40, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                      const Text("Active Staff Locations", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Divider(),
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.zero,
                          children: staffList,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}