import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'desktop_shell.dart';
import 'i18n.dart';

class WindowControls extends StatelessWidget {
  const WindowControls({super.key});

  @override
  Widget build(BuildContext context) {
    Widget button(String label, IconData icon, VoidCallback action, {bool close = false}) {
      return IconButton(
        tooltip: label,
        onPressed: action,
        icon: Icon(icon, size: 18),
        style:
            IconButton.styleFrom(
              shape: const RoundedRectangleBorder(),
              fixedSize: const Size(46, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ).copyWith(
              backgroundColor: close
                  ? WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.hovered) ? const Color(0xffc42b1c) : null,
                    )
                  : null,
              foregroundColor: close
                  ? WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.hovered) ? Colors.white : null,
                    )
                  : null,
            ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(t('最小化到托盘', 'Minimize to tray'), Icons.move_to_inbox_outlined, windowManager.hide),
        const SizedBox(height: 16, child: VerticalDivider(width: 1)),
        button(t('最小化', 'Minimize'), Icons.remove, DesktopShell.minimize),
        ValueListenableBuilder(
          valueListenable: DesktopShell.maximized,
          builder: (context, maximized, _) => maximized
              ? button(t('还原', 'Restore'), Icons.filter_none_rounded, windowManager.unmaximize)
              : button(t('最大化', 'Maximize'), Icons.crop_square_rounded, windowManager.maximize),
        ),
        button(t('关闭窗口并保留托盘图标', 'Close to tray'), Icons.close, windowManager.close, close: true),
      ],
    );
  }
}
