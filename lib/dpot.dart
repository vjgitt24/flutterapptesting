import 'package:flutter/material.dart';

void main() {
  runApp(ITMSApp());
}

class ITMSApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "ITMS Login",
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blueAccent,
        colorScheme: ColorScheme.dark(primary: Colors.blueAccent, secondary: Colors.cyanAccent),
      ),
      home: LoginPage(),
    );
  }
}

/// 🔑 Login Page
class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController userController = TextEditingController();
  final TextEditingController passController = TextEditingController();

  String? role;

  // Dummy credentials
  final Map<String, Map<String, String>> users = {
    "admin": {"password": "admin123", "role": "Admin"},
    "engineer": {"password": "eng123", "role": "Engineer"},
    "technician": {"password": "tech123", "role": "Technician"},
  };

  void login() {
    String username = userController.text.trim().toLowerCase();
    String password = passController.text.trim();

    if (users.containsKey(username) && users[username]!["password"] == password) {
      setState(() {
        role = users[username]!["role"];
      });
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => DashboardScreen(role: role!)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Invalid username or password")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.train, size: 80, color: Colors.cyanAccent),
              SizedBox(height: 20),
              Text("ITMS Login", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              SizedBox(height: 40),

              TextField(
                controller: userController,
                decoration: InputDecoration(
                  labelText: "Username",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              SizedBox(height: 20),

              TextField(
                controller: passController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Password",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              SizedBox(height: 30),

              ElevatedButton(
                onPressed: login,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black,
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 14)),
                child: Text("Login"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 🏠 Dashboard (Role-Based)
class DashboardScreen extends StatelessWidget {
  final String role;
  DashboardScreen({required this.role});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("$role Dashboard"),
        centerTitle: true,
      ),
      body: Center(
        child: Text(
          "Welcome $role 👋\n\nHere you can access your role-specific features.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
