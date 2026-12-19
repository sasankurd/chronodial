import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../services/account_service.dart';
import '../services/haptic_service.dart';
import '../theme/chrono_theme.dart';

/// Public privacy policy (served next to the web app).
const String kPrivacyPolicyUrl = 'https://chronodial.b5gnjhd6jj.workers.dev/privacy.html';

/// Settings → Account. Signed out: a short explanation and the two sign-in
/// buttons. Signed in: an engraved "caseback" plate with the owner's
/// initials, sync status and account actions.
class AccountSection extends StatefulWidget {
  const AccountSection({super.key, required this.account, required this.accent});

  final AccountService? account;
  final Color accent;

  @override
  State<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<AccountSection> {
  AccountProvider? _busy;
  String? _error;

  Future<void> _signIn(AccountProvider provider) async {
    final account = widget.account;
    if (account == null || _busy != null) return;
    HapticService.tap();
    setState(() {
      _busy = provider;
      _error = null;
    });
    final result = await account.signIn(provider);
    if (!mounted) return;
    setState(() {
      _busy = null;
      _error = switch (result) {
        null || AccountError.cancelled => null,
        AccountError.notConfigured => L.t('account.unavailable'),
        AccountError.failed => L.t('account.error'),
      };
    });
  }

  Future<void> _confirmDelete() async {
    final account = widget.account;
    if (account == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ChronoColors.surface,
        content: Text(L.t('account.deleteConfirm'), style: ChronoType.label),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(L.t('account.cancel'), style: TextStyle(color: ChronoColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(L.t('account.deleteYes'), style: const TextStyle(color: ChronoColors.signalRed)),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final result = await account.deleteAccount();
    if (!mounted) return;
    if (result == AccountError.failed) setState(() => _error = L.t('account.error'));
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    if (account == null) return _signedOut(available: false);
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) {
        final user = account.user;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: user == null
              ? _signedOut(available: account.available)
              : _signedIn(account, user.displayName, user.email),
        );
      },
    );
  }

  Widget _signedOut({required bool available}) {
    final light = ChronoColors.palette.isLight;
    return _Plate(
      key: const ValueKey('signed-out'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L.t('account.pitch'),
            style: ChronoType.label.copyWith(
              color: ChronoColors.textSecondary,
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 16),
          Opacity(
            opacity: available ? 1 : 0.4,
            child: IgnorePointer(
              ignoring: !available,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Apple's own button, as its guidelines require.
                  SizedBox(
                    height: 48,
                    child: _busy == AccountProvider.apple
                        ? const _Spinner()
                        : SignInWithAppleButton(
                            text: L.t('account.apple'),
                            height: 48,
                            style: light
                                ? SignInWithAppleButtonStyle.black
                                : SignInWithAppleButtonStyle.white,
                            borderRadius: const BorderRadius.all(Radius.circular(12)),
                            onPressed: () => _signIn(AccountProvider.apple),
                          ),
                  ),
                  const SizedBox(height: 10),
                  _GoogleButton(
                    busy: _busy == AccountProvider.google,
                    onTap: () => _signIn(AccountProvider.google),
                  ),
                ],
              ),
            ),
          ),
          if (!available) ...[
            const SizedBox(height: 12),
            Text(
              L.t('account.unavailable'),
              style: ChronoType.label.copyWith(fontSize: 12, color: ChronoColors.textTertiary),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: ChronoType.label.copyWith(fontSize: 12, color: ChronoColors.signalRed),
            ),
          ],
          const SizedBox(height: 6),
          const _PrivacyLink(),
        ],
      ),
    );
  }

  Widget _signedIn(AccountService account, String? name, String? email) {
    final shown = (name?.trim().isNotEmpty ?? false) ? name!.trim() : (email ?? '');
    final status = account.syncing
        ? (L.t('account.syncing'), widget.accent)
        : account.lastSyncFailed
            ? (L.t('account.error'), ChronoColors.signalRed)
            : (_syncedText(account.lastSync), const Color(0xFF30D158));

    return _Plate(
      key: const ValueKey('signed-in'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Monogram(text: _initials(shown), accent: widget.accent, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ChronoType.label.copyWith(fontSize: 18, fontWeight: FontWeight.w300),
                    ),
                    if (email != null && email != shown) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: ChronoType.label.copyWith(
                          fontSize: 12,
                          color: ChronoColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(color: status.$2, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            status.$1,
                            maxLines: 2,
                            style: ChronoType.label.copyWith(
                              fontSize: 12,
                              color: ChronoColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: account.syncing
                      ? null
                      : () {
                          HapticService.tap();
                          account.sync();
                        },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: widget.accent,
                    side: BorderSide(color: widget.accent.withValues(alpha: 0.6)),
                    minimumSize: const Size.fromHeight(44),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(L.t('account.syncNow')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton(
                  onPressed: () {
                    HapticService.tap();
                    account.signOut();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: ChronoColors.textPrimary,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(L.t('account.signOut')),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: ChronoType.label.copyWith(fontSize: 12, color: ChronoColors.signalRed),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _PrivacyLink(),
              TextButton(
                onPressed: _confirmDelete,
                style: TextButton.styleFrom(foregroundColor: ChronoColors.signalRed),
                child: Text(L.t('account.delete')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _syncedText(DateTime? at) {
    if (at == null) return L.t('account.never');
    final diff = DateTime.now().difference(at);
    final String time;
    if (diff.inMinutes < 1) {
      time = L.t('account.justNow');
    } else if (diff.inMinutes < 60) {
      time = L.t('account.minAgo', {'n': diff.inMinutes});
    } else {
      time = '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    }
    return L.t('account.synced', {'time': time});
  }

  String _initials(String name) {
    final parts = name.split(RegExp(r'[\s@._-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '·';
    final first = parts.first.characters.first;
    final second = parts.length > 1 ? parts[1].characters.first : '';
    return (first + second).toUpperCase();
  }
}

/// The plate the whole section sits on: a recessed panel with a double
/// hairline, like the inside of a watch case.
class _Plate extends StatelessWidget {
  const _Plate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ChronoColors.hairline),
      ),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 18, 6),
        decoration: BoxDecoration(
          color: ChronoColors.background,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: ChronoColors.hairlineSoft),
        ),
        child: child,
      ),
    );
  }
}

/// Engraved initials inside concentric caseback rings.
class _Monogram extends StatelessWidget {
  const _Monogram({required this.text, required this.accent, required this.size});

  final String text;
  final Color accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _CasebackPainter(accent: accent),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: ChronoColors.textPrimary,
              fontSize: size * 0.3,
              fontWeight: FontWeight.w300,
              letterSpacing: ChronoType.track(1),
            ),
          ),
        ),
      ),
    );
  }
}

class _CasebackPainter extends CustomPainter {
  _CasebackPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final p = ChronoColors.palette;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(colors: [p.surfaceHigh, p.surface])
            .createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = p.hairline;
    canvas.drawCircle(c, r - 0.5, ring);
    canvas.drawCircle(c, r * 0.8, ring);
    // Fine engraved graduations between the rings.
    final tick = Paint()
      ..strokeWidth = 0.8
      ..color = p.textTertiary.withValues(alpha: 0.6);
    for (var i = 0; i < 60; i++) {
      final a = i * 2 * math.pi / 60;
      final d = Offset(math.cos(a), math.sin(a));
      final inner = i % 5 == 0 ? r * 0.84 : r * 0.9;
      canvas.drawLine(c + d * inner, c + d * (r * 0.96), tick);
    }
    // A single accent marker at 12 o'clock.
    canvas.drawCircle(c + Offset(0, -r * 0.9), 1.6, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_CasebackPainter old) => old.accent != accent;
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: busy ? null : onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: ChronoColors.textPrimary,
          backgroundColor: ChronoColors.surface,
          side: BorderSide(color: ChronoColors.hairline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
        child: busy
            ? const _Spinner()
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Swap for Google's official "G" asset if you add it to
                  // assets/ (developers.google.com/identity/branding-guidelines).
                  Icon(Icons.account_circle_outlined, size: 20, color: ChronoColors.textSecondary),
                  const SizedBox(width: 10),
                  Flexible(child: Text(L.t('account.google'), overflow: TextOverflow.ellipsis)),
                ],
              ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: ChronoColors.textSecondary),
        ),
      );
}

class _PrivacyLink extends StatelessWidget {
  const _PrivacyLink();

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => launchUrl(Uri.parse(kPrivacyPolicyUrl), mode: LaunchMode.externalApplication),
      style: TextButton.styleFrom(
        foregroundColor: ChronoColors.textSecondary,
        padding: EdgeInsets.zero,
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Text(L.t('account.privacy'), style: const TextStyle(fontSize: 12)),
    );
  }
}
