import 'dart:convert';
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
  // 🌍 ආරම්භක සිතියම ලංකාව මැදින්
  final LatLng _centerLocation = const LatLng(7.8731, 80.7718);

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    // Web ද Mobile ද කියලා Check කරනවා
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWebScreen = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 🚨 Web එකේදී AppBar එක ඕනේ නෑ
      appBar: !isWebScreen ? AppBar(
        title: Text('Live Staff Tracking', style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
        elevation: 1,
        centerTitle: true,
      ) : null,

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('live_locations').where('isSharing', isEqualTo: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          bool noData = !snapshot.hasData || snapshot.data!.docs.isEmpty;

          List<Marker> markers = [];
          List<Widget> staffList = [];

          if (!noData) {
            for (var doc in snapshot.data!.docs) {
              var data = doc.data() as Map<String, dynamic>;

              // 💡 User ID එක ගන්නවා (Doc ID එක හෝ userId field එක)
              String userId = data['userId'] ?? doc.id;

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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.redAccent, width: 1.5),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
                        ),
                        child: Text(name.split(" ")[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black)),
                      ),
                      const Icon(Icons.location_on, color: Colors.redAccent, size: 36),
                    ],
                  ),
                ),
              );

              // 📝 List Item එක
              staffList.add(
                Container(
                  margin: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
                    boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),

                    // 🔥 FutureBuilder එකක් දාලා users collection එකෙන් profile picture එක ගන්නවා
                    leading: FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
                      builder: (context, userSnapshot) {
                        ImageProvider? profileImage;

                        if (userSnapshot.hasData && userSnapshot.data!.exists) {
                          var userData = userSnapshot.data!.data() as Map<String, dynamic>;
                          String? base64String = userData['profileImageBase64'];

                          if (base64String != null && base64String.isNotEmpty) {
                            try {
                              profileImage = MemoryImage(base64Decode(base64String));
                            } catch (e) {
                              // error
                            }
                          }
                        }

                        return CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.blueAccent.withOpacity(0.1),
                          backgroundImage: profileImage,
                          child: profileImage == null
                              ? const Icon(Icons.person, color: Colors.blueAccent)
                              : null,
                        );
                      },
                    ),

                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text('$role • Last seen at $timeStr', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600)),
                    ),
                    trailing: InkWell(
                      onTap: () {
                        _mapController.move(position, 16.0); // 🚀 Map එක යොමු කිරීම
                      },
                      borderRadius: BorderRadius.circular(50),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.my_location, color: Colors.green, size: 20),
                      ),
                    ),
                  ),
                ),
              );
            }
          }

          // ==========================================
          // 💻 WEB / DESKTOP LAYOUT
          // ==========================================
          if (isWebScreen) {
            return Row(
              children: [
                Expanded(
                  flex: 7,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _centerLocation,
                          initialZoom: 7.5,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.staff_sync_new',
                          ),
                          MarkerLayer(markers: markers),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border(left: BorderSide(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05))),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Text("Active Staff Locations", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                        ),
                        const Divider(height: 1),
                        const SizedBox(height: 16),
                        Expanded(
                          child: noData
                              ? _buildNoDataWidget()
                              : ListView(
                            padding: const EdgeInsets.only(bottom: 24),
                            children: staffList,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          // ==========================================
          // 📱 MOBILE LAYOUT
          // ==========================================
          return Stack(
            children: [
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
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))],
                  ),
                  child: Column(
                    children: [
                      Container(margin: const EdgeInsets.only(top: 10, bottom: 15), height: 5, width: 50, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
                      const Text("Active Staff Locations", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Expanded(
                        child: noData
                            ? _buildNoDataWidget()
                            : ListView(
                          padding: const EdgeInsets.only(bottom: 20),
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

  Widget _buildNoDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_off, size: 60, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text("No staff currently sharing location", style: TextStyle(fontSize: 16, color: Colors.grey)),
        ],
      ),
    );
  }
}