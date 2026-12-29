import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../screens/auth/auth_widgets.dart' show showMessage;
import '../services/auth/auth_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';

// Small pieces of the new Figma design, shared by many screens.

// Saves without waiting (the phone's copy shows the change at once).
// Shows [done] now, and an error later if the server refuses.
// [undo], if given, puts an Undo button on the message.
// Animation time, or none when the phone asks for reduced motion.
Duration motionTime(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

void saveInBackground(
  BuildContext context,
  Future<void> saving,
  String done, {
  Future<void> Function()? undo,
}) {
  final messenger = ScaffoldMessenger.of(context);
  saving.catchError((Object e) {
    messenger.showSnackBar(_errorBar(e));
  });
  // An older message would make this one (and its Undo) wait in line.
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(done),
      duration: const Duration(seconds: 6),
      // Screen-reader users keep the Undo button until they close it.
      persist: undo != null && MediaQuery.accessibleNavigationOf(context),
      action: undo == null
          ? null
          : SnackBarAction(
              label: 'Undo',
              onPressed: () => undo().catchError((Object e) {
                messenger.showSnackBar(_errorBar(e));
              }),
            ),
    ),
  );
}

// Offline the server never answers, so a save waits at most this long.
// The phone already keeps the change and sends it when back online.
const serverWait = Duration(seconds: 5);

// Waits for the save. Shows [done] (if given) and returns true when it
// worked; shows the error and returns false when the server refused.
Future<bool> saveAndWait(
  BuildContext context,
  Future<void> saving, [
  String? done,
]) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await saving.timeout(serverWait);
  } on TimeoutException {
    // Offline: carry on, but still report a later refusal.
    saving.catchError((Object e) {
      messenger.showSnackBar(_errorBar(e));
    });
  } catch (e) {
    messenger.showSnackBar(_errorBar(e));
    return false;
  }
  if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
  return true;
}

SnackBar _errorBar(Object e) =>
    SnackBar(content: Text(e is AuthException ? e.message : '$e'));

// A Figma icon from assets/images/icon_<name>.png.
// [color] repaints it, e.g. grey -> green while a field is focused.
class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, this.size = 19, this.color});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icon_$name.png',
      width: size,
      height: size,
      color: color,
      excludeFromSemantics: true,
    );
  }
}

enum BigButtonStyle { primary, outline, soft, gold, danger }

// The full-width rounded button. Shows a spinner while [loading].
class BigButton extends StatelessWidget {
  const BigButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = BigButtonStyle.primary,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final BigButtonStyle style;
  final bool loading;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (style) {
      BigButtonStyle.primary => (
        AppColors.brandPrimary,
        AppColors.textOnPrimary,
      ),
      BigButtonStyle.outline => (
        AppColors.surfaceWhite,
        AppColors.neutralBlack,
      ),
      BigButtonStyle.soft => (
        AppColors.brandPrimarySoft,
        AppColors.brandPrimaryDark,
      ),
      BigButtonStyle.gold => (AppColors.statusProGold, AppColors.neutralBlack),
      BigButtonStyle.danger => (AppColors.statusError, AppColors.textOnPrimary),
    };
    final gold = style == BigButtonStyle.gold;
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        // Keep the colors while the spinner shows.
        disabledBackgroundColor: background,
        disabledForegroundColor: foreground,
        minimumSize: Size.fromHeight(gold ? 56 : 52),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.button,
          side: style == BigButtonStyle.outline
              ? const BorderSide(color: AppColors.borderSubtle)
              : BorderSide.none,
        ),
        textStyle: gold ? AppTextStyles.titleBase : AppTextStyles.titleSmall,
      ),
      child: loading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: foreground,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[icon!, const SizedBox(width: 9)],
                // Big text shrinks to fit the button instead of "Conf…".
                Flexible(
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
                ),
              ],
            ),
    );
  }
}

// The Google "G" for the Continue with Google buttons.
const googleIcon = Image(
  image: AssetImage('assets/images/google_g.png'),
  width: 20,
  height: 20,
);

// A label and a white input box. The border is green while typing and red
// when there is an [error] (shown under the box).
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.prefixText,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.error,
    this.isPassword = false,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? icon; // null = no icon in the box
  final String? hint;
  final String? prefixText; // like 'Tk '
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final String? error;
  final bool isPassword;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  final _focus = FocusNode();
  bool _hidden = true; // password dots

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {})); // redraw the border color
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    final focused = _focus.hasFocus;
    // null = normal state.
    final Color? stateColor = error != null
        ? AppColors.statusError
        : focused
        ? AppColors.brandPrimary
        : null;
    final borderColor = error != null
        ? AppColors.statusError
        : stateColor ?? AppColors.borderSubtle;
    const noBorder = InputBorder.none;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTextStyles.bodySmallStrong.copyWith(
            color: stateColor ?? AppColors.textStrong,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          height: 54,
          padding: EdgeInsets.only(left: 14, right: widget.isPassword ? 8 : 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: AppRadius.button,
            border: Border.all(
              color: borderColor,
              width: stateColor == null ? 1 : 2,
            ),
          ),
          child: Row(
            children: [
              if (widget.icon != null) ...[
                AppIcon(
                  widget.icon!,
                  color: stateColor ?? AppColors.borderEmphasis,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  obscureText: widget.isPassword && _hidden,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  autofillHints: widget.autofillHints,
                  inputFormatters: widget.inputFormatters,
                  textCapitalization: widget.textCapitalization,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  cursorColor: AppColors.brandPrimary,
                  // All borders off: the Container above draws the box.
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.textDisabled,
                    ),
                    prefixText: widget.prefixText,
                    prefixStyle: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    isCollapsed: true,
                    filled: false,
                    border: noBorder,
                    enabledBorder: noBorder,
                    focusedBorder: noBorder,
                    errorBorder: noBorder,
                    focusedErrorBorder: noBorder,
                    disabledBorder: noBorder,
                  ),
                ),
              ),
              if (widget.isPassword)
                IconButton(
                  onPressed: () => setState(() => _hidden = !_hidden),
                  tooltip: _hidden ? 'Show password' : 'Hide password',
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints.tight(const Size(32, 40)),
                  icon: AppIcon(
                    _hidden ? 'eye_off' : 'eye',
                    color: AppColors.borderEmphasis,
                  ),
                ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ErrorLine(error),
          ),
      ],
    );
  }
}

// Red "(!) message" line.
class ErrorLine extends StatelessWidget {
  const ErrorLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppIcon('alert', size: 15),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.captionRegular.copyWith(
              color: AppColors.statusError,
            ),
          ),
        ),
      ],
    );
  }
}

// A tappable green text, like "Forgot password?" or "Log in".
class SmallLink extends StatelessWidget {
  const SmallLink(
    this.text, {
    super.key,
    required this.onTap,
    this.style = AppTextStyles.labelMedium,
    this.color = AppColors.brandPrimary,
  });

  final String text;
  final VoidCallback? onTap;
  final TextStyle style;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: const Size(0, 40),
      ),
      child: Text(text, style: style),
    );
  }
}

// "Already have an account? Log in" row.
class LinkRow extends StatelessWidget {
  const LinkRow(this.text, this.link, {super.key, required this.onTap});

  final String text;
  final String link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            text,
            style: AppTextStyles.bodyParagraph.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        SmallLink(link, onTap: onTap, style: AppTextStyles.labelLarge),
      ],
    );
  }
}

// "Resend in 0:42" counting down, then a "Resend" link that runs [onResend]
// and starts counting again. Stops people from asking for many emails.
class ResendTimer extends StatefulWidget {
  const ResendTimer({
    super.key,
    required this.onResend,
    this.style = AppTextStyles.labelLarge,
  });

  final Future<void> Function() onResend;
  final TextStyle style;

  @override
  State<ResendTimer> createState() => _ResendTimerState();
}

class _ResendTimerState extends State<ResendTimer> {
  static const _waitSeconds = 60;

  int _left = _waitSeconds;
  Timer? _timer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _left = _waitSeconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) timer.cancel();
      setState(() => _left--);
    });
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      await widget.onResend();
      if (!mounted) return;
      showMessage(context, 'Sent again. Check your email.');
      setState(_startTimer);
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_left > 0) {
      final seconds = (_left % 60).toString().padLeft(2, '0');
      return Text(
        'Resend in ${_left ~/ 60}:$seconds',
        style: widget.style.copyWith(color: AppColors.textSecondary),
      );
    }
    return SmallLink(
      'Resend',
      onTap: _sending ? null : _resend,
      style: widget.style,
    );
  }
}

// Flutter has no dashed border, so draw it: short dashes around the box.
// Use as CustomPaint(foregroundPainter: ...).
class DashedBorder extends CustomPainter {
  const DashedBorder({this.color = AppColors.brandPrimary, this.radius = 15});

  final Color color;
  final double radius;

  static const _dash = 4.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // Inset by half the line width so the line sits inside the box.
    final box = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      Radius.circular(radius),
    );
    for (final metric in (Path()..addRRect(box)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorder oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}

// The red "are you sure?" dialog (S19). True when the red button is tapped.
Future<bool> confirmDanger(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  String icon = 'trash',
}) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (_) => _DangerDialog(title, message, action, icon),
  );
  return sure == true;
}

class _DangerDialog extends StatelessWidget {
  const _DangerDialog(this.title, this.message, this.action, this.icon);

  final String title;
  final String message;
  final String action;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          color: AppColors.statusErrorSoft,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: AppIcon(icon, size: 22, color: AppColors.statusError),
        ),
      ),
      title: title,
      left: BigButton(
        'Cancel',
        style: BigButtonStyle.outline,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      right: BigButton(
        action,
        style: BigButtonStyle.danger,
        onPressed: () => Navigator.of(context).pop(true),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTextStyles.bodyParagraph.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

// The look of every dialog: a title, something under it and two buttons.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.icon,
    required this.title,
    required this.child,
    required this.left,
    required this.right,
  });

  final Widget? icon;
  final String title;
  final Widget child;
  final Widget left;
  final Widget right; // the main button

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // A long list scrolls; the buttons stay.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (icon != null) ...[icon!, const SizedBox(height: 12)],
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleXLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    child,
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(flex: 136, child: left),
                const SizedBox(width: 10),
                Expanded(flex: 160, child: right),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Asks for one line of text, like a name. Null when canceled.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  required String action,
  required String emptyError,
  required int maxLength,
  String text = '',
  String? hint,
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _TextDialog(title, label, action, emptyError, maxLength, text, hint),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog(
    this.title,
    this.label,
    this.action,
    this.emptyError,
    this.maxLength,
    this.text,
    this.hint,
  );

  final String title;
  final String label;
  final String action;
  final String emptyError;
  final int maxLength;
  final String text;
  final String? hint;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _controller = TextEditingController(text: widget.text);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = widget.emptyError);
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      left: BigButton(
        'Cancel',
        style: BigButtonStyle.outline,
        onPressed: () => Navigator.of(context).pop(),
      ),
      right: BigButton(widget.action, onPressed: _save),
      child: AppField(
        label: widget.label,
        controller: _controller,
        hint: widget.hint,
        error: _error,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        inputFormatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _save(),
      ),
    );
  }
}

// The one button on every page that is empty until there is a student.
class AddFirstStudentButton extends StatelessWidget {
  const AddFirstStudentButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => BigButton(
    'Add your first student',
    icon: const AppIcon('plus', size: 18, color: AppColors.textOnPrimary),
    onPressed: onPressed,
  );
}

// The round + above the tab bar that adds a student.
class AddFab extends StatelessWidget {
  const AddFab({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.brandPrimary,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: 'Add student',
        onPressed: onPressed,
        constraints: BoxConstraints.tight(const Size(56, 56)),
        icon: const AppIcon('plus', size: 24, color: AppColors.textOnPrimary),
      ),
    );
  }
}
