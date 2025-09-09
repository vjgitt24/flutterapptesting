import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:universal_html/html.dart' as html;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// ---------------- PDF Export Helper ----------------
Future<void> exportPdfUniversal({
  required String fileName,
  required pw.Document pdf,
  required BuildContext context,
}) async {
  try {
    final bytes = await pdf.save();

    if (kIsWeb) {
      // -------- WEB (download trigger) --------
      final blob = html.Blob([bytes], 'application/pdf');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute("download", fileName)
        ..click();
      html.Url.revokeObjectUrl(url);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report downloaded: $fileName')),
      );
    } else {
      // -------- MOBILE/DESKTOP --------
      final dir = await getApplicationDocumentsDirectory();
      final file = File("${dir.path}/$fileName");
      await file.writeAsBytes(bytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report saved: ${file.path}')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('PDF export failed: $e')),
    );
  }
}

void main() {
  runApp(ITMSApp());
}

/// ---------------- Main App (single-file ITMS) ----------------
class ITMSApp extends StatefulWidget {
  @override
  _ITMSAppState createState() => _ITMSAppState();
}

class _ITMSAppState extends State<ITMSApp> {
  bool _isDark = true;
  void toggleTheme() => setState(() => _isDark = !_isDark);

  @override
  Widget build(BuildContext context) {
    final darkTheme = ThemeData.dark().copyWith(
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      scaffoldBackgroundColor: const Color(0xFF071421),
      primaryColor: Colors.cyanAccent,
      colorScheme: ColorScheme.dark(
          primary: Colors.cyanAccent, secondary: Colors.cyanAccent),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black),
      ),
    );

    final lightTheme = ThemeData.light().copyWith(
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
      primaryColor: Colors.blue,
      colorScheme:
          ColorScheme.light(primary: Colors.blue, secondary: Colors.cyan),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ITMS Prototype',
      theme: _isDark ? darkTheme : lightTheme,
      home: SplashScreen(onFinish: () {
        Navigator.of(navigatorKey.currentContext!).pushReplacement(
          MaterialPageRoute(
              builder: (_) => LoginPage(onLogin: (role) {
                    Navigator.of(navigatorKey.currentContext!).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => OnboardingScreen(
                          onDone: () {
                            Navigator.of(navigatorKey.currentContext!)
                                .pushReplacement(
                              MaterialPageRoute(
                                  builder: (_) => DashboardScreen(
                                      role: role, onThemeToggle: toggleTheme)),
                            );
                          },
                        ),
                      ),
                    );
                  })),
        );
      }),
      navigatorKey: navigatorKey,
    );
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// ---------------- Splash Screen ----------------
class SplashScreen extends StatefulWidget {
  final VoidCallback onFinish;
  SplashScreen({required this.onFinish});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctr;
  @override
  void initState() {
    super.initState();
    _ctr = AnimationController(vsync: this, duration: Duration(seconds: 2));
    _ctr.forward();
    Timer(Duration(seconds: 3), widget.onFinish);
  }

  @override
  void dispose() {
    _ctr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: FadeTransition(
          opacity: _ctr,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 64,
                backgroundColor: Colors.cyanAccent.withOpacity(0.15),
                child: Icon(Icons.train, size: 64, color: Colors.cyanAccent),
              ),
              SizedBox(height: 20),
              Text('Intelligent Track Monitoring System',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.cyanAccent)),
              SizedBox(height: 8),
              Text('Prototype · Track Recording & Monitoring',
                  style: TextStyle(color: Colors.white70)),
              SizedBox(height: 24),
              CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(Colors.cyanAccent))
            ],
          ),
        ),
      ),
    );
  }
}

/// ---------------- Login ----------------
class LoginPage extends StatefulWidget {
  final Function(String role) onLogin;
  LoginPage({required this.onLogin});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController userCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  final Map<String, Map<String, String>> users = {
    "admin": {"password": "admin123", "role": "Admin"},
    "engineer": {"password": "eng123", "role": "Engineer"},
    "technician": {"password": "tech123", "role": "Technician"},
  };

  void _login() {
    final u = userCtrl.text.trim().toLowerCase();
    final p = passCtrl.text.trim();
    if (users.containsKey(u) && users[u]!["password"] == p) {
      widget.onLogin(users[u]!["role"]!);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Invalid login")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.lock, size: 70, color: Colors.cyanAccent),
            SizedBox(height: 20),
            Text("Login to ITMS",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 30),
            TextField(
                controller: userCtrl,
                decoration: InputDecoration(
                    labelText: "Username", border: OutlineInputBorder())),
            SizedBox(height: 20),
            TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: InputDecoration(
                    labelText: "Password", border: OutlineInputBorder())),
            SizedBox(height: 30),
            ElevatedButton(onPressed: _login, child: Text("Login")),
          ]),
        ),
      ),
    );
  }
}

/// ---------------- Onboarding ----------------
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  OnboardingScreen({required this.onDone});
  @override
  _OnboardingScreenState createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _p = PageController();
  int idx = 0;

  final List<Map<String, String>> pages = [
    {
      'title': 'Smart Railway Monitoring',
      'desc': 'Realtime track geometry, crack detection & reports.'
    },
    {
      'title': 'Map-based Chainage',
      'desc': 'Google Map links for railway track points.'
    },
    {'title': 'Export & Alerts', 'desc': 'PDF exports & real-time alerts.'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _p,
                onPageChanged: (i) => setState(() => idx = i),
                itemCount: pages.length,
                itemBuilder: (_, i) {
                  final p = pages[i];
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.track_changes,
                          size: 92, color: Colors.cyanAccent),
                      SizedBox(height: 20),
                      Text(p['title']!,
                          style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.cyanAccent)),
                      SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30.0),
                        child: Text(p['desc']!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70)),
                      )
                    ],
                  );
                },
              ),
            ),
            Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pages.length, (i) {
                  return AnimatedContainer(
                      duration: Duration(milliseconds: 250),
                      margin: EdgeInsets.all(6),
                      width: idx == i ? 18 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: idx == i ? Colors.cyanAccent : Colors.grey,
                          borderRadius: BorderRadius.circular(6)));
                })),
            SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: ElevatedButton(
                onPressed: () {
                  if (idx == pages.length - 1)
                    widget.onDone();
                  else
                    _p.nextPage(
                        duration: Duration(milliseconds: 400),
                        curve: Curves.easeInOut);
                },
                style:
                    ElevatedButton.styleFrom(minimumSize: Size.fromHeight(48)),
                child: Text(idx == pages.length - 1 ? 'Get started' : 'Next'),
              ),
            ),
            SizedBox(height: 30)
          ],
        ),
      ),
    );
  }
}

/// ---------------- TrackPoint model ----------------
class TrackPoint {
  final String id;
  final String title;
  final String subtitle;
  final double lat;
  final double lon;
  final String status; // "monitoring", "resolved", "unresolved"
  final Color color;

  TrackPoint(
      {required this.id,
      required this.title,
      required this.subtitle,
      required this.lat,
      required this.lon,
      required this.status,
      required this.color});

  String mapsLink() =>
      'https://www.google.com/maps?q=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}';
}

/// ---------------- Chainage Segment ----------------
class ChainageSegment {
  final int startMeter;
  final int endMeter;
  final String trackType;
  final List<String> alerts;
  final String description;

  ChainageSegment({
    required this.startMeter,
    required this.endMeter,
    required this.trackType,
    required this.alerts,
    required this.description,
  });
}

/// ---------------- Dashboard (role-aware) ----------------
class DashboardScreen extends StatefulWidget {
  final String role;
  final VoidCallback onThemeToggle;
  DashboardScreen({required this.role, required this.onThemeToggle});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final Random _rnd = Random();
  double gauge = 1435,
      alignment = 0.5,
      twist = 1.2,
      wear = 12.5,
      vAcc = 0.8,
      lAcc = 0.6;
  int chainage = 100;
  late Timer timer;
  List<double> _gaugeHistory = [];
  final FlutterLocalNotificationsPlugin _fln =
      FlutterLocalNotificationsPlugin();

  final List<TrackPoint> _points = [
    TrackPoint(
        id: 'p1',
        title: 'Crack -> monitoring',
        subtitle: 'Between Delhi-Ghaziabad',
        lat: 28.650200,
        lon: 77.315600,
        status: 'monitoring',
        color: Colors.blue),
    TrackPoint(
        id: 'p2',
        title: 'Crack -> resolved',
        subtitle: 'Between Mumbai-Thane',
        lat: 19.180000,
        lon: 72.963000,
        status: 'resolved',
        color: Colors.green),
    TrackPoint(
        id: 'p3',
        title: 'Crack -> unresolved',
        subtitle: 'Between Chennai-Arakkonam',
        lat: 13.118000,
        lon: 80.027500,
        status: 'unresolved',
        color: Colors.red),
  ];

  final List<ChainageSegment> _chainageSegments = [
    ChainageSegment(
      startMeter: 100,
      endMeter: 200,
      trackType: 'Mainline',
      alerts: ['Minor crack'],
      description:
          'Chainage 100-200 m: Minor crack detected. Sampling interval: 25 cm (400 samples/km). GPS mapping linked. Weekly inspection recommended.',
    ),
    ChainageSegment(
      startMeter: 200,
      endMeter: 300,
      trackType: 'Loop',
      alerts: [],
      description:
          'Chainage 200-300 m: No recent alerts. Standard track inspection applies. GPS mapping available.',
    ),
    ChainageSegment(
      startMeter: 300,
      endMeter: 400,
      trackType: 'Mainline',
      alerts: ['High rail wear'],
      description:
          'Chainage 300-400 m: High rail wear detected. Immediate maintenance recommended. Gauge: 1435 mm, Wear: 16.8%. Video frames linked.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    final initialSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    _fln.initialize(initialSettings);

    for (int i = 0; i < 20; i++)
      _gaugeHistory.add(1435 + _rnd.nextDouble() * 4 - 2);

    timer = Timer.periodic(Duration(seconds: 2), (t) {
      setState(() {
        gauge = 1435 + _rnd.nextDouble() * 6 - 3;
        alignment = _rnd.nextDouble() * 2;
        twist = _rnd.nextDouble() * 3;
        wear = _rnd.nextDouble() * 22;
        vAcc = _rnd.nextDouble() * 2;
        lAcc = _rnd.nextDouble() * 2;
        chainage += 25;

        _gaugeHistory.add(gauge);
        if (_gaugeHistory.length > 40) _gaugeHistory.removeAt(0);
      });

      if (wear > 16)
        _notify("Rail wear alert",
            "Wear ${wear.toStringAsFixed(1)}% at chainage $chainage m");
    });
  }

  Future<void> _notify(String title, String body) async {
    await _fln.show(
        0,
        title,
        body,
        NotificationDetails(
            android: AndroidNotificationDetails('itms_ch', 'ITMS Alerts',
                importance: Importance.defaultImportance,
                priority: Priority.defaultPriority)));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  /// -------- PDF Export (using universal helper) --------
  Future<void> _exportPdfReport() async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('ITMS Quick Report', style: pw.TextStyle(fontSize: 22)),
            pw.SizedBox(height: 10),
            pw.Text('Chainage: $chainage m'),
            pw.Text('Gauge: ${gauge.toStringAsFixed(1)} mm'),
            pw.Text('Alignment: ${alignment.toStringAsFixed(2)} mm'),
            pw.Text('Twist: ${twist.toStringAsFixed(2)} mm/m'),
            pw.Text('Wear: ${wear.toStringAsFixed(1)} %'),
            pw.Text('Vertical Acc: ${vAcc.toStringAsFixed(2)} g'),
            pw.Text('Lateral Acc: ${lAcc.toStringAsFixed(2)} g'),
            pw.SizedBox(height: 20),
            pw.Text('Track Points:'),
            for (var p in _points)
              pw.Text('- ${p.title} (${p.subtitle}) -> ${p.mapsLink()}'),
            pw.SizedBox(height: 20),
            pw.Text('Chainage Segments:'),
            for (var c in _chainageSegments)
              pw.Text(
                  '- ${c.startMeter}-${c.endMeter} m | ${c.trackType} | Alerts: ${c.alerts.join(", ")}\n  ${c.description}'),
          ],
        ),
      ),
    );

    await exportPdfUniversal(
      fileName: "itms_report_${DateTime.now().millisecondsSinceEpoch}.pdf",
      pdf: pdf,
      context: context,
    );
  }

  Widget _buildStatusCard(TrackPoint p) {
    return InkWell(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => DetailPage(point: p))),
      child: Card(
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: p.color.withOpacity(0.08),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(children: [
            CircleAvatar(
                backgroundColor: p.color.withOpacity(0.18),
                child: Icon(Icons.location_on, color: p.color)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.title,
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(p.subtitle,
                        style: TextStyle(color: Colors.white70, fontSize: 13)),
                  ]),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                  color: p.color, borderRadius: BorderRadius.circular(8)),
              child: Text(p.status.toUpperCase(),
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            )
          ]),
        ),
      ),
    );
  }

  Future<void> _openMap(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri))
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    else
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not open map')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ITMS Dashboard (${widget.role})'),
        centerTitle: true,
        actions: [
          IconButton(
              icon: Icon(Icons.color_lens_outlined),
              onPressed: widget.onThemeToggle),
          IconButton(
              icon: Icon(Icons.picture_as_pdf), onPressed: _exportPdfReport),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openMap(
            'https://www.google.com/maps/search/railway+track+between+stations'),
        icon: Icon(Icons.map),
        label: Text('View Tracks'),
        backgroundColor: Colors.cyanAccent,
        foregroundColor: Colors.black,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            gauge += 0.5;
            chainage += 10;
            _gaugeHistory.add(gauge);
            if (_gaugeHistory.length > 40) _gaugeHistory.removeAt(0);
          });
        },
        child: ListView(
          padding: EdgeInsets.all(12),
          children: [
            Text('Crack Detection Status',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            _buildStatusCard(_points[0]),
            _buildStatusCard(_points[1]),
            _buildStatusCard(_points[2]),
            SizedBox(height: 14),

            Text('Track Geometry (Gauge) — Sparkline',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Container(
              height: 140,
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withOpacity(0.03)),
              child: Column(children: [
                Expanded(child: Sparkline(data: _gaugeHistory)),
                SizedBox(height: 8),
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Gauge: ${gauge.toStringAsFixed(1)} mm',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('Chainage: ${chainage} m',
                          style: TextStyle(color: Colors.white70)),
                    ])
              ]),
            ),
            SizedBox(height: 16),

            Row(children: [
              Expanded(
                  child: _metricTile(
                      'Alignment',
                      '${alignment.toStringAsFixed(2)} mm',
                      Icons.timeline,
                      Colors.orange)),
              SizedBox(width: 8),
              Expanded(
                  child: _metricTile(
                      'Twist',
                      '${twist.toStringAsFixed(2)} mm/m',
                      Icons.swap_vert,
                      Colors.deepPurple)),
            ]),
            Row(children: [
              Expanded(
                  child: _metricTile(
                      'Rail Wear',
                      '${wear.toStringAsFixed(1)} %',
                      Icons.linear_scale,
                      Colors.brown)),
              SizedBox(width: 8),
              Expanded(
                  child: _metricTile('V Acc', '${vAcc.toStringAsFixed(2)} g',
                      Icons.vertical_align_top, Colors.indigo)),
            ]),
            SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: _metricTile('L Acc', '${lAcc.toStringAsFixed(2)} g',
                      Icons.swap_horiz, Colors.redAccent)),
              SizedBox(width: 8),
              const Expanded(child: SizedBox()),
            ]),
            SizedBox(height: 16),

            // --- Chainage Details Section
            Text('Chainage Details',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            ..._chainageSegments.map((seg) => Card(
                  color: Colors.cyanAccent.withOpacity(0.1),
                  margin: EdgeInsets.symmetric(vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Chainage ${seg.startMeter}-${seg.endMeter} m',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          SizedBox(height: 6),
                          Text('Track Type: ${seg.trackType}'),
                          Text(
                              'Alerts: ${seg.alerts.isEmpty ? "None" : seg.alerts.join(", ")}'),
                          SizedBox(height: 6),
                          Text(seg.description,
                              style: TextStyle(
                                  fontSize: 12, color: Colors.white70)),
                        ]),
                  ),
                )),

            SizedBox(height: 16),

            Text('Map Track Points',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            ..._points.map((p) => ListTile(
                  leading: Icon(Icons.place, color: p.color),
                  title: Text(p.title),
                  subtitle: Text(
                      '${p.subtitle}\nLat:${p.lat.toStringAsFixed(4)}, Lon:${p.lon.toStringAsFixed(4)}',
                      style: TextStyle(fontSize: 12)),
                  isThreeLine: true,
                  trailing: IconButton(
                      icon: Icon(Icons.map),
                      onPressed: () => _openMap(p.mapsLink())),
                )),

            SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: () => _exportPdfReport(),
              icon: Icon(Icons.download),
              label: Text('Export Quick Report (PDF)'),
            ),

            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _metricTile(String title, String value, IconData ic, Color color) {
    return Card(
      color: color.withOpacity(0.08),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8),
        child: Column(children: [
          Icon(ic, size: 30, color: color),
          SizedBox(height: 6),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text(title, style: TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
    );
  }
}

/// ---------------- Sparkline (simple custom animated) ----------------
class Sparkline extends StatelessWidget {
  final List<double> data;
  Sparkline({required this.data});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SparkPainter(data),
      size: Size.infinite,
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> data;
  _SparkPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paintLine = Paint()
      ..color = Colors.cyanAccent
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    final paintFill = Paint()..color = Colors.cyanAccent.withOpacity(0.08);

    final minV = data.reduce(min);
    final maxV = data.reduce(max);
    final range = (maxV - minV) == 0 ? 1.0 : (maxV - minV);

    final stepX = size.width / (data.length - 1);
    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final dx = i * stepX;
      final dy = size.height - ((data[i] - minV) / range) * size.height;
      if (i == 0)
        path.moveTo(dx, dy);
      else
        path.lineTo(dx, dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fillPath, paintFill);
    canvas.drawPath(path, paintLine);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) => true;
}

/// ---------------- Detail Page ----------------
class DetailPage extends StatelessWidget {
  final TrackPoint point;
  DetailPage({required this.point});

  Future<void> _openMap(String url, BuildContext ctx) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri))
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    else
      ScaffoldMessenger.of(ctx)
          .showSnackBar(SnackBar(content: Text('Could not open map')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(point.title)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
                backgroundColor: point.color.withOpacity(0.2),
                child: Icon(Icons.location_on, color: point.color)),
            SizedBox(width: 12),
            Expanded(
                child: Text(point.subtitle,
                    style: TextStyle(fontWeight: FontWeight.bold))),
            Text(point.status.toUpperCase(),
                style:
                    TextStyle(color: point.color, fontWeight: FontWeight.bold)),
          ]),
          SizedBox(height: 16),
          Text('Coordinates: ${point.lat}, ${point.lon}',
              style: TextStyle(color: Colors.white70)),
          SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _openMap(point.mapsLink(), context),
            icon: Icon(Icons.map),
            label: Text('Open on Google Maps'),
          ),
          SizedBox(height: 14),
          Text('Details:', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text(
              'This sample detail shows how the app would present information for a detected crack or track anomaly. In a real system this would include sensor frames, timestamped video, and maintenance history.'),
        ]),
      ),
    );
  }
}
