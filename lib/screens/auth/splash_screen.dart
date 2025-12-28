import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/screens/auth/login_screen.dart';
import 'package:dailyfuel_fyp/screens/user/home_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/organization_home_screen.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/services/habit_service.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/reward_service.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    await Future.delayed(const Duration(seconds: 2)); // Display splash for 2 seconds
    if (!mounted) return;
    
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.checkAuthStatus();
    
    // Connect habit service with challenge service for automatic progress tracking
    final habitService = Provider.of<HabitService>(context, listen: false);
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final rewardService = Provider.of<RewardService>(context, listen: false);
    habitService.setChallengeService(challengeService);
    habitService.setRewardService(rewardService);
    
    if (!mounted) return;
    
    if (authService.isAuthenticated) {
      if (authService.isOrganization) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const OrganizationHomeScreen()),
        );
      } else {
        // Refresh user-specific data before navigating
        await authService.refreshUserData();
        await habitService.initializeHabits(authService.currentUser!.id);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Image.asset(
                  'assets/images/dailyfuel_logo.png',
                  width: 500,
                  height: 500,
                  fit: BoxFit.contain,
                ),
                Positioned(
                  bottom: 80, // 
                  left: 0,
                  right: 0,
                  child: Text(
                    'Build sustainable habits, one step at a time',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          blurRadius: 8,
                          color: Colors.white.withOpacity(0.7),
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            
            // Loading indicator
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}