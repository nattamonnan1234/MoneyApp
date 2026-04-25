import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'transaction/add_transaction_page.dart';
import 'firebase_options.dart';
import 'account_page.dart'; // ดึงหน้าบัญชีมาใช้
import 'overview_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'transaction/transaction_page.dart';
import 'wallet/wallet_page.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'login_page.dart';

void main() async {
  // 1. ต้องมีบรรทัดนี้เป็นอันดับแรกสุด! ขาดไม่ได้เลย
  WidgetsFlutterBinding.ensureInitialized();

  // 2. ตั้งค่า Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 3. โหลดพจนานุกรมภาษาไทย (ต้องมีคำว่า await ข้างหน้าด้วย)
  await initializeDateFormatting('th_TH', null);

  // 4. รันแอป
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker',
      theme: ThemeData(
        primaryColor: Colors.amber,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber, brightness: Brightness.light),
        useMaterial3: true,
        textTheme: GoogleFonts.itimTextTheme(Theme.of(context).textTheme),
      ),
      themeMode: ThemeMode.light,
      debugShowCheckedModeBanner: false,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasData) return const MainScreen();
          return const LoginPage();
        },
      ),
    );
  }
}
// ==========================================
// ก๊อปปี้ตั้งแต่บรรทัดนี้ ไปวางต่อท้าย class MyApp
// ==========================================

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0; // ตั้งค่าเริ่มต้นให้เปิดมาที่หน้า "ภาพรวม"

  // รายชื่อหน้าจอทั้ง 4 หน้า
  final List<Widget> _pages = [
    const OverviewPage(),
    const TransactionPage(),
    const WalletPage(),
    const AccountPage(),
  ];

  // ฟังก์ชันเรียกหน้าจอเพิ่มกระเป๋าจากหน้า WalletPage มาใช้ตรงนี้
  void _showAddWalletFromMain() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddWalletSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const LoginPage();
    }
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wallets')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 🔴 ถ้าตรวจพบว่า "ยังไม่มีกระเป๋าเงินเลย" ให้แสดงหน้าจอบังคับสร้าง
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Scaffold(
            backgroundColor: Colors.amber[50],
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(30.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet,
                      size: 100,
                      color: Colors.amber,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'เริ่มต้นใช้งาน',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'คุณยังไม่มีกระเป๋าเงินเลย\nกรุณาสร้างกระเป๋าเงินใบแรกเพื่อเริ่มบันทึกข้อมูลครับ',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber[700],
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: _showAddWalletFromMain,
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text(
                        'สร้างกระเป๋าเงินใบแรก',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // 🟢 ถ้ามีกระเป๋าแล้ว ให้แสดงหน้าจอ Dashboard ตามปกติ
        return Scaffold(
          body: _pages[_currentIndex],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            type: BottomNavigationBarType.fixed,
            selectedItemColor: Colors.amber[800],
            unselectedItemColor: Colors.grey,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.pie_chart),
                label: 'ภาพรวม',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long),
                label: 'ธุรกรรม',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet),
                label: 'กระเป๋า',
              ),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: 'บัญชี'),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: Colors.amber[300],
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddTransactionPage(),
                ),
              );
            },
            child: const Icon(Icons.add, color: Colors.black87),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
        );
      },
    );
  }
}
