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
      title: 'ArtifactTone',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0D0D),
        colorScheme: const ColorScheme.dark(
          surface: Color(0xFF161616),
          primary: Colors.white,
          onPrimary: Colors.black,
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
      backgroundColor: const Color(0xFF0D0D0D),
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
          color: const Color(0xFF121212),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          ),
        ),
        child: NavigationBar(
          height: 66,
          backgroundColor: Colors.transparent,
          indicatorColor: Colors.white.withValues(alpha: 0.12),
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined, color: Colors.white54),
              selectedIcon: Icon(Icons.qr_code_scanner, color: Colors.white),
              label: 'Scanner',
            ),
            NavigationDestination(
              icon: Icon(Icons.collections_bookmark_outlined,
                  color: Colors.white54),
              selectedIcon:
                  Icon(Icons.collections_bookmark, color: Colors.white),
              label: 'Arsip',
            ),
          ],
        ),
      ),
    );
  }
}
