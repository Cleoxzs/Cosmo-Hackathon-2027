import 'package:material_ui/material_ui.dart';
import 'screens/archive_screen.dart';
import 'screens/scanner_screen.dart';
import 'services/archive_store.dart';
import 'services/audio_engine_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ArtifactToneApp());
}

class ArtifactToneApp extends StatelessWidget {
  const ArtifactToneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ArtifactTone — History Through The Time',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF3E9D7),
        colorScheme: const ColorScheme.light(
          surface: Color(0xFFEADBC3),
          primary: Color(0xFF1E1813),
          onPrimary: Color(0xFFF6EDE0),
          secondary: Color(0xFF6D5236),
        ),
        useMaterial3: true,
      ),
      home: const _HomeShell(),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  final AudioEngineService _audioEngine = AudioEngineService();
  final ArchiveStore _archiveStore = ArchiveStore();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _audioEngine.init();
  }

  @override
  void dispose() {
    _audioEngine.dispose();
    _archiveStore.dispose();
    super.dispose();
  }

  Future<void> _onTabSelected(int index) async {
    if (index == _currentIndex) return;
    await _audioEngine.stopAll();
    if (!mounted) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3E9D7),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ScannerScreen(
            audioEngine: _audioEngine,
            archiveStore: _archiveStore,
          ),
          ArchiveScreen(
            audioEngine: _audioEngine,
            archiveStore: _archiveStore,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFEADBC3),
          border: Border(
            top: BorderSide(
              color: const Color(0xFF6D5236).withValues(alpha: 0.22),
            ),
          ),
        ),
        child: NavigationBar(
          height: 66,
          backgroundColor: Colors.transparent,
          indicatorColor: const Color(0xFF6D5236).withValues(alpha: 0.16),
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined,
                  color: Color(0xFF6D5236)),
              selectedIcon:
                  Icon(Icons.qr_code_scanner, color: Color(0xFF1E1813)),
              label: 'Scanner',
            ),
            NavigationDestination(
              icon: Icon(Icons.collections_bookmark_outlined,
                  color: Color(0xFF6D5236)),
              selectedIcon:
                  Icon(Icons.collections_bookmark, color: Color(0xFF1E1813)),
              label: 'Archive',
            ),
          ],
        ),
      ),
    );
  }
}
