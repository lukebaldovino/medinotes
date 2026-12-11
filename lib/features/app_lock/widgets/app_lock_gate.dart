import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/app_lock_provider.dart';
import '../screens/app_lock_screen.dart';

/// Sits above the Navigator (via MaterialApp.builder) and hides the whole app
/// behind [AppLockScreen] while locked. The app underneath keeps its state, so
/// unlocking returns the user exactly where they were.
class AppLockGate extends StatefulWidget {
  final Widget child;

  const AppLockGate({super.key, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = context.read<AppLockProvider>();
    if (state == AppLifecycleState.paused) {
      lock.onAppBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      lock.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockProvider>();
    final auth = context.watch<AuthProvider>();

    if (auth.isInitialized && !auth.isAuthenticated && lock.isLocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AppLockProvider>().clearLockWithoutAuth();
      });
    }

    final waitingForLockState = auth.isAuthenticated && !lock.isInitialized;
    final showLock = auth.isAuthenticated && lock.isInitialized && lock.isLocked;
    final hideContent = waitingForLockState || showLock;

    return Stack(
      children: [
        Visibility(
          visible: !hideContent,
          maintainState: true,
          child: widget.child,
        ),
        if (waitingForLockState)
          const Positioned.fill(child: ColoredBox(color: AppColors.background)),
        if (showLock) const Positioned.fill(child: AppLockScreen()),
      ],
    );
  }
}
