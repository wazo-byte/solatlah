// ======================== SECTION 1: IMPORT PACKAGES ========================
import 'package:flutter/material.dart';
import 'package:waktu_solat_lib/waktu_solat_lib.dart' as waktu_solat;

// ======================== SECTION 2: APP STARTING POINT ========================
void main() {
  runApp(const MyApp());
}

// ======================== SECTION 3: MAIN APP WIDGET ========================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solatlah - Istiqamah dalam solat',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: Color(
            0xFF000000,
          ), // Main black - affects buttons, highlights
          onPrimary: Color(0xFFFFFFFF), // Text on black elements
          background: Color(0xFFFFFFFF), // App background
          onBackground: Color(0xFF000000), // Main text color
          surface: Color(0xFFFFFFFF), // Cards, dropdowns
          onSurface: Color(0xFF000000), // Text on surfaces
          surfaceVariant: Color(0xFFF5F5F5), // Light gray for variations
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w300),
          displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w400),
          // For lighter/darker text: use Color(0xFF000000) for black, Color(0xFF666666) for gray
        ),
        cardTheme: const CardThemeData(
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Color(0xFFE0E0E0), width: 1), // Adjust here
          ),
        ),
      ),
      darkTheme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFFFFF), // White as primary
          onPrimary: Color(0xFF000000), // Black text on white
          background: Color(0xFF000000), // Black background
          onBackground: Color(0xFFFFFFFF), // White text
          surface: Color(0xFF121212), // Near-black surfaces
          onSurface: Color(0xFFFFFFFF), // White text on surfaces
          surfaceVariant: Color(0xFF1E1E1E), // Dark gray variant
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w300),
          displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w400),
        ),
        cardTheme: const CardThemeData(
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Color(0xFF333333), width: 1),
          ),
        ),
      ),
      home: const PrayerTimesScreen(),
    );
  }
}

// ======================== SECTION 4: MAIN SCREEN WITH ZONE SELECTOR ========================
class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  // STATE VARIABLES
  List<waktu_solat.ZoneInfo> _allZones = [];
  waktu_solat.ZoneInfo? _selectedZone;
  waktu_solat.PrayerTime? _todaysPrayer;
  bool _isLoadingZones = true;
  bool _isLoadingTimes = false;
  String _errorMessage = '';

  // This runs ONCE when the screen is created
  @override
  void initState() {
    super.initState();
    _loadAllZones();
  }

  // FUNCTION 1: Load all available JAKIM zones
  Future<void> _loadAllZones() async {
    try {
      final client = waktu_solat.WaktuSolatClient();
      final List<waktu_solat.ZoneInfo> zones = await client.getZones();

      setState(() {
        _allZones = zones;
        _isLoadingZones = false;
        _errorMessage = '';

        // Auto-select first zone if available
        if (zones.isNotEmpty) {
          _selectedZone = zones.first;
          _fetchPrayerTimes();
        }
      });
    } catch (e) {
      print('Error loading zones: $e');
      setState(() {
        _isLoadingZones = false;
        _errorMessage = 'Failed to load zones. Check internet connection.';
      });
    }
  }

  // FUNCTION 2: Fetch prayer times for the SELECTED zone (USING SIMPLER METHOD)
  Future<void> _fetchPrayerTimes() async {
    if (_selectedZone == null) return;

    setState(() {
      _isLoadingTimes = true;
      _errorMessage = '';
    });

    try {
      final client = waktu_solat.WaktuSolatClient();

      // Use the simpler method for today's prayer times
      final prayerTime = await client.getPrayerTimeByDate(
        _selectedZone!.jakimCode,
        DateTime.now(),
      );

      if (prayerTime != null) {
        setState(() {
          _todaysPrayer = prayerTime;
          _isLoadingTimes = false;
        });
        print(
          'Successfully loaded prayer times for ${_selectedZone!.jakimCode}',
        );
      } else {
        print('API returned null for today\'s prayer times');
        setState(() {
          _todaysPrayer = null;
          _isLoadingTimes = false;
          _errorMessage = 'No prayer times available for today.';
        });
      }
    } catch (e) {
      print('Error fetching prayer times: $e');
      setState(() {
        _isLoadingTimes = false;
        _todaysPrayer = null;
        _errorMessage = 'Failed to load prayer times. Try again.';
      });
    }
  }

  // HELPER: Format Unix timestamp to readable time
  String _formatTime(int? unixTimestamp) {
    if (unixTimestamp == null) return '--:--';
    final date = DateTime.fromMillisecondsSinceEpoch(unixTimestamp * 1000);
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  // HELPER: Calculate which prayer is next
  String _getNextPrayer() {
    if (_todaysPrayer == null) return 'No data';

    final now = DateTime.now().toLocal();
    final nowInSeconds = now.millisecondsSinceEpoch ~/ 1000;

    // List of prayers in order
    final prayers = [
      {'name': 'Fajr', 'time': _todaysPrayer!.fajr},
      {'name': 'Syuruk', 'time': _todaysPrayer!.syuruk},
      {'name': 'Dhuhr', 'time': _todaysPrayer!.dhuhr},
      {'name': 'Asr', 'time': _todaysPrayer!.asr},
      {'name': 'Maghrib', 'time': _todaysPrayer!.maghrib},
      {'name': 'Isha', 'time': _todaysPrayer!.isha},
    ];

    for (var prayer in prayers) {
      final prayerTime = prayer['time'] as int?;
      if (prayerTime != null && prayerTime > nowInSeconds) {
        final timeUntil = Duration(seconds: prayerTime - nowInSeconds);
        final hours = timeUntil.inHours;
        final minutes = timeUntil.inMinutes % 60;

        if (hours > 0) {
          return '${prayer['name']} in $hours h $minutes min';
        } else {
          return '${prayer['name']} in $minutes min';
        }
      }
    }

    // If all prayers passed today, next is Fajr tomorrow
    return 'Fajr tomorrow';
  }

  // BUILD: Define the UI layout
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SOLATLAH - Istiqamah dalam solat')),
      body: _isLoadingZones
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 20),
                  Text('Loading Malaysian zones...'),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ===== ZONE SELECTION DROPDOWN =====
                  Card(
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 12.0,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Colors.blue,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'SELECT YOUR LOCATION',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                DropdownButton<waktu_solat.ZoneInfo>(
                                  value: _selectedZone,
                                  isExpanded: true,
                                  underline: const SizedBox(),
                                  hint: const Text('Choose zone...'),
                                  items: _allZones.map((zone) {
                                    return DropdownMenuItem<
                                      waktu_solat.ZoneInfo
                                    >(
                                      value: zone,
                                      child: Text(
                                        '${zone.jakimCode} - ${zone.negeri}',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (waktu_solat.ZoneInfo? newZone) {
                                    setState(() {
                                      _selectedZone = newZone;
                                      _todaysPrayer = null;
                                      _errorMessage = '';
                                    });
                                    if (newZone != null) {
                                      _fetchPrayerTimes();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Show district info if zone is selected
                  if (_selectedZone != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text(
                        _selectedZone!.daerah,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  // ===== NEXT PRAYER INFO =====
                  if (_todaysPrayer != null)
                    Card(
                      color: Colors.blue.shade50,
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.notifications_active,
                              color: Colors.blue,
                              size: 32,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'NEXT PRAYER',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.blue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    _getNextPrayer(),
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: const Color.fromARGB(
                                        255,
                                        115,
                                        139,
                                        204,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  // ===== ERROR MESSAGE =====
                  if (_errorMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Card(
                        color: Colors.red.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _errorMessage,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // ===== PRAYER TIMES HEADER =====
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12.0),
                    child: Text(
                      'TODAY\'S PRAYER TIMES',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ),

                  // ===== PRAYER TIMES DISPLAY =====
                  Expanded(
                    child: _selectedZone == null
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.location_off,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'Please select a zone',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _isLoadingTimes
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Loading prayer times...'),
                              ],
                            ),
                          )
                        : _todaysPrayer == null
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  'No prayer times available',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView(
                            children: [
                              _prayerTimeTile(
                                'Fajr',
                                _todaysPrayer!.fajr,
                                Icons.nightlight,
                              ),
                              _prayerTimeTile(
                                'Syuruk',
                                _todaysPrayer!.syuruk,
                                Icons.wb_sunny,
                              ),
                              _prayerTimeTile(
                                'Dhuhr',
                                _todaysPrayer!.dhuhr,
                                Icons.sunny,
                              ),
                              _prayerTimeTile(
                                'Asr',
                                _todaysPrayer!.asr,
                                Icons.brightness_medium,
                              ),
                              _prayerTimeTile(
                                'Maghrib',
                                _todaysPrayer!.maghrib,
                                Icons.nightlight_round,
                              ),
                              _prayerTimeTile(
                                'Isha',
                                _todaysPrayer!.isha,
                                Icons.bedtime,
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
      // Refresh button
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_selectedZone != null) {
            _fetchPrayerTimes();
          }
        },
        child: const Icon(Icons.refresh),
      ),
    );
  }

  // HELPER: Widget for each prayer time row
  Widget _prayerTimeTile(String name, int? time, IconData icon) {
    final isNext = _getNextPrayer().contains(name);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      color: isNext ? Colors.blue.shade50 : null,
      elevation: isNext ? 2 : 1,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isNext ? Colors.blue : Colors.blueGrey.shade100,
          child: Icon(icon, color: isNext ? Colors.white : Colors.blueGrey),
        ),
        title: Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isNext ? Colors.blue.shade800 : Colors.grey.shade800,
          ),
        ),
        trailing: Text(
          _formatTime(time),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isNext ? Colors.blue.shade800 : Colors.grey.shade900,
          ),
        ),
      ),
    );
  }
}
