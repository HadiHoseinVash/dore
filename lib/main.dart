import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'دوره‌های شیرینی و غذا',
      theme: ThemeData(
        primaryColor: Color(0xFFFFB6C1),
        scaffoldBackgroundColor: Color(0xFFFFF5E1),
        textTheme: TextTheme(
          bodyLarge: TextStyle(color: Colors.brown[800]),
          bodyMedium: TextStyle(color: Colors.brown[800]),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFFFF6347),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      home: Directionality(textDirection: TextDirection.rtl, child: CourseListPage()),
    );
  }
}

// ------------------- Course Model -------------------
class Course {
  final String title;
  final String description;
  final String imageUrl;

  Course({required this.title, required this.description, required this.imageUrl});
}

// ------------------- Main Page with Drawer -------------------
class CourseListPage extends StatefulWidget {
  @override
  _CourseListPageState createState() => _CourseListPageState();
}

class _CourseListPageState extends State<CourseListPage> {
  User? currentUser = FirebaseAuth.instance.currentUser;
  String? userDisplayName;
  String? userPhotoUrl;

  final List<Course> courses = [
    Course(
      title: "آموزش کیک شکلاتی",
      description: "یاد بگیر چطور یک کیک شکلاتی خوشمزه درست کنی.",
      imageUrl: "https://picsum.photos/id/1080/600/300",
    ),
    Course(
      title: "آموزش شیرینی تر سنتی",
      description: "شیرینی‌های سنتی ایرانی را به راحتی درست کن.",
      imageUrl: "https://picsum.photos/id/1084/600/300",
    ),
    Course(
      title: "دسرهای آسان و سریع",
      description: "دسرهای خوشمزه و سریع برای مهمانی‌ها.",
      imageUrl: "https://picsum.photos/id/1081/600/300",
    ),
  ];

  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.authStateChanges().listen((User? user) async {
      if (user == null) {
        setState(() {
          currentUser = null;
          userDisplayName = null;
          userPhotoUrl = null;
        });
      } else {
        final snapshot = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        setState(() {
          currentUser = user;
          userDisplayName = snapshot['email'] ?? user.email!.split('@')[0];
          userPhotoUrl = snapshot['photo_url'];
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("دوره‌ها"), backgroundColor: Color(0xFFFFB6C1)),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: Color(0xFFFFB6C1)),
              accountName: Text(userDisplayName ?? 'کاربر مهمان'),
              accountEmail: Text(currentUser?.email ?? 'ورود یا ثبت نام کنید'),
              currentAccountPicture: CircleAvatar(
                backgroundImage: userPhotoUrl != null
                    ? NetworkImage(userPhotoUrl!)
                    : NetworkImage("https://i.pravatar.cc/150?u=guest"),
                backgroundColor: Colors.white,
              ),
            ),
            if (currentUser == null) ...[
              ListTile(
                leading: Icon(Icons.login),
                title: Text('ورود'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => LoginPage()));
                },
              ),
              ListTile(
                leading: Icon(Icons.person_add),
                title: Text('ثبت نام'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterPage()));
                },
              ),
            ] else ...[
              ListTile(
                leading: Icon(Icons.logout),
                title: Text('خروج'),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  Navigator.pop(context);
                },
              ),
            ]
          ],
        ),
      ),
      body: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: courses.length,
        itemBuilder: (context, index) {
          final course = courses[index];
          return Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            margin: EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.network(
                    course.imageUrl,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(course.title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text(course.description),
                      SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: currentUser != null
                            ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text("دوره '${course.title}' انتخاب شد!"), backgroundColor: Colors.green),
                          );
                        }
                            : null,
                        child: Text("خرید دوره"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ------------------- Register Page -------------------
class RegisterPage extends StatefulWidget {
  @override
  _RegisterPageState createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void registerUser() async {
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (userCredential.user != null) {
        String uid = userCredential.user!.uid;
        String email = userCredential.user!.email!;
        await _firestore.collection('users').doc(uid).set({
          'email': email,
          'photo_url': 'https://i.pravatar.cc/150?u=$email',
          'created_at': FieldValue.serverTimestamp(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ثبت نام موفق!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      String message = 'خطایی رخ داد';
      if (e.code == 'weak-password') {
        message = 'پسورد وارد شده ضعیف است.';
      } else if (e.code == 'email-already-in-use') {
        message = 'این ایمیل قبلا ثبت شده است.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ثبت نام')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: emailController, decoration: InputDecoration(labelText: 'ایمیل'), keyboardType: TextInputType.emailAddress),
            TextField(controller: passwordController, decoration: InputDecoration(labelText: 'پسورد'), obscureText: true),
            SizedBox(height: 20),
            ElevatedButton(onPressed: registerUser, child: Text('ثبت نام')),
          ],
        ),
      ),
    );
  }
}

// ------------------- Login Page -------------------
class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  void loginUser() async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ورود موفق!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context);
    } on FirebaseAuthException {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ایمیل یا پسورد اشتباه است.'), backgroundColor: Colors.red),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ورود')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: emailController, decoration: InputDecoration(labelText: 'ایمیل'), keyboardType: TextInputType.emailAddress),
            TextField(controller: passwordController, decoration: InputDecoration(labelText: 'پسورد'), obscureText: true),
            SizedBox(height: 20),
            ElevatedButton(onPressed: loginUser, child: Text('ورود')),
          ],
        ),
      ),
    );
  }
}
