import 'package:flutter/material.dart';

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

// After a login, AuthGate (the first route) already shows home.
void goHome(BuildContext context) {
  Navigator.of(context).popUntil((route) => route.isFirst);
}

// Keeps content phone-width and centred on tablets and wide screens.
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child});

  static const width = 480.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1, // only as tall as the child, so it works in a bottom bar
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: width),
        child: child,
      ),
    );
  }
}
