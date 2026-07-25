import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// App-wide blocking loader.
///
/// Any code path can call [Loader.show] to dim the screen with a centered
/// spinner (and optional message) and [Loader.hide] when done. Backed by
/// an [OverlayEntry] inserted into the root [Navigator]'s overlay, so it
/// floats above every route — including dialogs.
///
/// Wire-up: pass [Loader.navigatorKey] to `MaterialApp(navigatorKey: ...)`.
/// Show/hide is safe to call from anywhere (no context needed). Multiple
/// `show()` calls stack; the overlay only disappears after a matching
/// number of `hide()` calls — convenient when two async ops both need a
/// loader.
class Loader {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static OverlayEntry? _entry;
  static int _depth = 0;
  static String? _message;

  /// Show the loader. Optional [message] is rendered under the spinner.
  /// Calls nest — every `show` needs a matching `hide`.
  static void show({String? message}) {
    _depth++;
    _message = message;
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) return;
    if (_entry != null) {
      _entry!.markNeedsBuild();
      return;
    }
    _entry = OverlayEntry(builder: (_) => _LoaderScrim(message: _message));
    overlay.insert(_entry!);
  }

  /// Remove one nesting level. When the count hits zero the overlay is
  /// removed.
  static void hide() {
    if (_depth > 0) _depth--;
    if (_depth == 0) {
      _entry?.remove();
      _entry = null;
      _message = null;
    }
  }

  /// Convenience wrapper: show, run [action], hide — even if the action
  /// throws. Returns the action's result.
  static Future<T> wrap<T>(Future<T> Function() action,
      {String? message}) async {
    show(message: message);
    try {
      return await action();
    } finally {
      hide();
    }
  }
}

class _LoaderScrim extends StatelessWidget {
  final String? message;
  const _LoaderScrim({this.message});

  @override
  Widget build(BuildContext context) {
    // The overlay sits ABOVE MaterialApp's Scaffold tree but isn't itself
    // inside a Material. A bare Text in that context renders with the
    // debug "missing Material" yellow underlines. Wrapping in a
    // transparent Material gives every descendant Text a proper text
    // style ancestor without affecting visuals.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
      children: [
        const ModalBarrier(color: Colors.black54, dismissible: false),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
                if (message != null && message!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    message!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                      fontFamily: 'Poppins',
                      fontFamilyFallback: ['NotoSans'],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
    );
  }
}
