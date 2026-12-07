import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../controllers/home_controller.dart';
import '../../controllers/token_controller.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'my_token_screen.dart';
import 'profile_screen.dart';

class UserShell extends StatefulWidget {
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    final home = Get.find<HomeController>();
    final tokenCtrl = Get.find<TokenController>();
    home.loadOrganizations();
    tokenCtrl.loadMyTokens();
    tokenCtrl.bindRealtimeListeners();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onTrackTokenTap: () => setState(() => _currentIndex = 1)),
      const MyTokenScreen(embeddedInTab: true),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() => _currentIndex = idx);
          if (idx == 1 || idx == 2) {
            Get.find<TokenController>().loadMyTokens();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number_rounded),
            label: 'My Tokens',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
