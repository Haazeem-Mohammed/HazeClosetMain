import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/biometric_service.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// A professional-grade App Lock widget that mirrors banking-app / WhatsApp
/// biometric behaviour.
///
/// Key behaviours:
/// ─────────────────────────────────────────────────────────────────────────
/// 1. [inactive] is IGNORED – notification shade, system dialogs, and the
///    initial share-sheet popup do NOT trigger a lock.
/// 2. Lock is triggered ONLY on the [paused] → [resumed] transition, i.e.
///    the user actually left the app (home screen / task switcher / another app).
/// 3. A 30-second GRACE PERIOD allows quick multi-tasking without a prompt.
/// 4. [_isAuthenticating] flag prevents duplicate / looping prompts.
/// 5. [_needsAuthentication] tracks the pending-lock state accurately.
class AppLockWrapper extends StatefulWidget {
  final Widget child;
  const AppLockWrapper({super.key, required this.child});

  @override
  State<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends State<AppLockWrapper>
    with WidgetsBindingObserver {
  // ── Services ────────────────────────────────────────────────────────────
  final BiometricService _biometricService = BiometricService();

  // ── State Flags ─────────────────────────────────────────────────────────

  /// Whether the lock overlay is currently visible.
  bool _isLocked = false;

  /// Whether app-lock has been enabled by the user in Settings.
  bool _appLockEnabled = false;

  /// Prevents a second authenticate() call while one dialog is already open.
  bool _isAuthenticating = false;

  /// Set to true when the app enters [paused]; cleared after auth succeeds.
  /// This is the single source of truth for "should we challenge the user?"
  bool _needsAuthentication = false;

  // ── Session Tracking ────────────────────────────────────────────────────

  /// Timestamp recorded when the app goes to [paused].
  DateTime? _pausedAt;

  /// Grace period: if the user returns within this window, skip the prompt.
  static const Duration _gracePeriod = Duration(seconds: 30);

  // ── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initLockStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // ── App Lifecycle Observer ────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb) return; // Not applicable on web

    switch (state) {
      // ─── INACTIVE ─────────────────────────────────────────────────────
      // Covers: notification shade, system dialogs, share-sheet, permission
      // popups, incoming call UI. We deliberately do NOTHING here so that
      // these OS-level overlays do not trigger a lock.
      case AppLifecycleState.inactive:
        break;

      // ─── PAUSED ───────────────────────────────────────────────────────
      // The app is genuinely in the background (home screen / another app).
      // Record the time; set the pending-auth flag.
      case AppLifecycleState.paused:
        if (_appLockEnabled) {
          _pausedAt = DateTime.now();
          _needsAuthentication = true;
        }
        break;

      // ─── RESUMED ──────────────────────────────────────────────────────
      // App is foregrounded again. Only act when we actually went through
      // [paused] (flag is set) and the biometric dialog isn't already open.
      case AppLifecycleState.resumed:
        if (_appLockEnabled && _needsAuthentication && !_isAuthenticating) {
          _evaluateGracePeriodAndLock();
        }
        break;

      // ─── DETACHED / HIDDEN ────────────────────────────────────────────
      default:
        break;
    }
  }

  // ── Logic Helpers ────────────────────────────────────────────────────────

  /// Checks how long the app was backgrounded. If within the grace period,
  /// silently unlock; otherwise show the lock overlay and prompt.
  void _evaluateGracePeriodAndLock() {
    final now = DateTime.now();
    final elapsed = _pausedAt != null
        ? now.difference(_pausedAt!)
        : _gracePeriod + const Duration(seconds: 1);

    if (elapsed <= _gracePeriod) {
      // Within grace period – clear the flag, no prompt needed.
      _needsAuthentication = false;
      return;
    }

    // Beyond grace period → show lock screen and trigger biometric.
    setState(() => _isLocked = true);
    _authenticate();
  }

  /// Reads SharedPreferences once at startup and, if lock is enabled,
  /// immediately challenges the user (cold-start protection).
  Future<void> _initLockStatus() async {
    if (kIsWeb) return;

    _appLockEnabled = await _biometricService.isAppLockEnabled();

    if (_appLockEnabled) {
      // On a cold start we always require authentication.
      setState(() {
        _isLocked = true;
        _needsAuthentication = true;
      });
      _authenticate();
    }
  }

  /// Refreshes [_appLockEnabled] from prefs (called by the Profile screen
  /// toggle via [refreshLockSetting] if needed, or on every resume).
  Future<void> _refreshLockSetting() async {
    _appLockEnabled = await _biometricService.isAppLockEnabled();
  }

  /// Shows the biometric / device-credential prompt.
  /// Guards against concurrent calls with [_isAuthenticating].
  Future<void> _authenticate() async {
    if (_isAuthenticating) return;

    _isAuthenticating = true;

    try {
      // Re-read the setting in case it was toggled while the app was backgrounded.
      await _refreshLockSetting();

      if (!_appLockEnabled) {
        // Lock was disabled while the app was away – just unlock silently.
        setState(() => _isLocked = false);
        _needsAuthentication = false;
        return;
      }

      final authenticated = await _biometricService.authenticate();

      if (authenticated) {
        setState(() => _isLocked = false);
        _needsAuthentication = false;
      }
      // If authentication failed / was cancelled, _isLocked stays true and
      // the user can tap "Unlock" again from the overlay.
    } finally {
      // Small delay so the OS 'resumed' event that fires after the biometric
      // dialog dismisses does not immediately re-trigger the observer.
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_isLocked) _buildLockOverlay(context),
      ],
    );
  }

  Widget _buildLockOverlay(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          SystemNavigator.pop();
        }
      },
      child: Material(
        color: Colors.transparent,
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Frosted-glass blur on top of the app content.
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                color: AppColors.white.withValues(alpha: 0.85),
              ),
            ),

            // Lock UI centred on screen.
            SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ── Icon ───────────────────────────────────────────────
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.08),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      size: 52,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Title ──────────────────────────────────────────────
                  Text('App Locked', style: AppTextStyles.heading1),

                  const SizedBox(height: 8),

                  // ── Sub-title ──────────────────────────────────────────
                  Text(
                    'Authenticate to access HazeCloset',
                    style: AppTextStyles.bodyLight,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 52),

                  // ── Fingerprint Button ─────────────────────────────────
                  ElevatedButton.icon(
                    onPressed: _isAuthenticating ? null : _authenticate,
                    icon: const Icon(Icons.fingerprint,
                        color: Colors.white, size: 22),
                    label: Text(
                      _isAuthenticating ? 'Verifying…' : 'Verify',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.primary.withValues(alpha: 0.6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
