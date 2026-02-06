import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

class TrayController with TrayListener, WindowListener {
  static final TrayController _instance = TrayController._internal();
  factory TrayController() => _instance;
  TrayController._internal();

  Future<void> init() async {
    await trayManager.setIcon(
      Platform.isWindows
          ? 'assets/images/app_icon.ico'
          : 'assets/images/app_icon.png',
    );

    await trayManager.setToolTip('ADB WiFi Manager');

    final List<MenuItem> items = [
      MenuItem(key: 'show_window', label: 'Show'),
      MenuItem(key: 'hide_window', label: 'Hide'),
      MenuItem.separator(),
      MenuItem(key: 'exit_app', label: 'Exit'),
    ];
    await trayManager.setContextMenu(Menu(items: items));
    trayManager.addListener(this);
    windowManager.addListener(this);
  }

  @override
  void onTrayIconMouseDown() {
    windowManager.show();
    windowManager.focus();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) async {
    switch (menuItem.key) {
      case 'show_window':
        await windowManager.show();
        await windowManager.focus();
        break;
      case 'hide_window':
        await windowManager.hide();
        break;
      case 'exit_app':
        await windowManager.destroy();
        exit(0);
    }
  }

  @override
  void onWindowClose() async {
    bool isPreventClose = await windowManager.isPreventClose();
    if (isPreventClose) {
      await windowManager.hide();
    }
  }
}
