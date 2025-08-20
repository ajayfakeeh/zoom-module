import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zoom_module/Modules/zoom/repository/zoom_repository.dart';
import 'package:zoom_module/home_screen.dart';
import 'package:zoom_module/modules/zoom/view/zoom_screen.dart';
import 'package:zoom_module/services/firebase_service.dart';
import 'modules/zoom/view_model/zoom_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🧱 Enable immersive sticky UI mode: full screen with transient system bars.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // 🎨 Customize system UI overlays for dark mode (dark background, light icons).
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, // Transparent status bar.
      systemNavigationBarColor: Colors.black, // Black navigation bar.
      statusBarIconBrightness: Brightness.light, // Light icons on status bar.
      systemNavigationBarIconBrightness:
          Brightness.light, // Light nav bar icons.
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  runApp(const MyApp());
}

/// The root widget of the app.
/// Handles receiving method calls from native code to start Zoom sessions.
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Map<String, dynamic>? _zoomArgs;

  // MethodChannel for communicating with native platform code.
  static const MethodChannel _channel = MethodChannel('flutter_zoom_videosdk');

  @override
  void initState() {
    super.initState();

    // Register the native method call handler.
    _channel.setMethodCallHandler(_handleNativeMethodCall);
    debugPrint("[MyApp] Initialized MethodChannel handler.");
  }

  /// Handles calls from native platform via MethodChannel.
  ///
  /// Expects 'joinSession' method with arguments containing Zoom session details.
  Future<void> _handleNativeMethodCall(MethodCall call) async {
    debugPrint("[MyApp] Received native method call: ${call.method}");

    if (call.method == 'joinSession') {
      try {
        final args = Map<String, dynamic>.from(call.arguments);
        debugPrint("[MyApp] joinSession args: $args");

        // Update state with new Zoom session arguments to rebuild UI.
        setState(() {
          _zoomArgs = args;
        });
      } catch (e, stacktrace) {
        debugPrint("[MyApp] Error processing joinSession args: $e");
        debugPrint(stacktrace.toString());
      }
    } else {
      debugPrint("[MyApp] Unhandled native method: ${call.method}");
    }
  }

  @override
  Widget build(BuildContext context) {
    print(_zoomArgs);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ZoomCubit(
            repo: ZoomRepository(fs: FirebaseService()),
            appKey: _zoomArgs!['appKey'],
            appSecret: _zoomArgs!['appSecret'],
            sessionDetails: _zoomArgs!['sessionDetails'],
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: Colors.black,
          colorScheme: const ColorScheme.dark().copyWith(
            primary: Colors.blueAccent,
            secondary: Colors.lightBlueAccent,
          ),
          snackBarTheme: const SnackBarThemeData(
            backgroundColor: Colors.grey,
            contentTextStyle: TextStyle(color: Colors.white),
          ),
        ),
        home: HomeScreen(zoomArgs: _zoomArgs),
      ),
    );
  }
}
