import 'package:flutter/material.dart';
import '../ui.dart';
import 'customize.dart';
import 'dashboard.dart';
import 'dialer.dart';
import 'dnd.dart';
import 'emergency.dart';
import 'messages.dart';
import 'more.dart';
import 'perms.dart';
import 'privacy.dart';
import 'recents.dart';
import 'settings.dart';
import 'shield.dart';

const _tabTypes = {'home', 'dialer', 'recents', 'messages', 'shield', 'emergency'};

Widget pageFor(String id) {
  switch (id) {
    case 'home': return const DashboardPage();
    case 'dialer': return const DialerPage();
    case 'recents': return const RecentsPage();
    case 'messages': return const MessagesPage();
    case 'shield': return const ShieldPage();
    case 'emergency': return const EmergencyPage();
    case 'contacts': return const ContactsPage();
    case 'recordings': return const RecordingsPage();
    case 'stats': return const StatsPage();
    case 'backup': return const BackupPage();
    case 'perms': return const PermsPage();
    case 'customize': return const CustomizePage();
    case 'settings': return const SettingsPage();
    case 'privacy': return const PrivacyPage();
    case 'iconLib': return const IconGallery();
    default: return const DashboardPage();
  }
}

void openPage(BuildContext c, String id) {
  final w = pageFor(id);
  Navigator.push(c, MaterialPageRoute(
    builder: (_) => _tabTypes.contains(id) ? Scaffold(backgroundColor: Colors.transparent, body: SafeArea(child: Pushed(child: w))) : w,
  ));
}

void openDnd(BuildContext c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const DndPage()));
