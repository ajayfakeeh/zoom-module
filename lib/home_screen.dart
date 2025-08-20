import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zoom_module/Modules/zoom/repository/zoom_repository.dart';
import 'package:zoom_module/Modules/zoom/view_model/zoom_cubit.dart';
import 'package:zoom_module/modules/zoom/view/zoom_screen.dart';
import 'package:zoom_module/services/firebase_service.dart';
import 'package:zoom_module/zoom_launcher.dart';

class HomeScreen extends StatelessWidget {
  final Map? zoomArgs;

  const HomeScreen({super.key, required this.zoomArgs});

  @override
  Widget build(BuildContext context) {
    if (zoomArgs == null) {
      return const Scaffold(
        body: Center(child: Text("Waiting for Zoom parameters...")),
      );
    }

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ZoomCubit(
            repo: ZoomRepository(fs: FirebaseService()),
            appKey: zoomArgs!['appKey'],
            appSecret: zoomArgs!['appSecret'],
            sessionDetails: zoomArgs!['sessionDetails'],
          ),
        ),
      ],
      child: Scaffold(
        body: FutureBuilder<Widget>(
          future: ZoomLauncher.initializeAndGetVideoChatWidget(
            appKey: zoomArgs!['appKey'],
            appSecret: zoomArgs!['appSecret'],
            sessionDetails: zoomArgs!['sessionDetails'],
          ),
          builder: (context, snapshot) {
            print("snapshot.data ${snapshot.data}");
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text("Error: ${snapshot.error}"));
            } else {
              return ZoomScreen();
            }
          },
        ),
      ),
    );
  }
}
