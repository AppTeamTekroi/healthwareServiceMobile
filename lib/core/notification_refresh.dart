import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';

import '../customerFeatures/controller/service_controller.dart';
import '../enginnerFeatures/Engcontroller/enginnerService_controller.dart';
import '../enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import '../managerFeatures/ManagerController/managerService_controller.dart';

/// Re-fetches only the data list that a push actually changed, so a new/updated
/// call or spare shows up immediately — no manual pull-to-refresh needed.
///
/// The section is chosen from `data.topic` (set by the server), falling back to
/// keywords in the title/body. Only controllers that are currently registered
/// (i.e. the tabs the logged-in role uses) are refreshed, and individual
/// failures are swallowed so one bad refresh never blocks the others.
Future<void> refreshOnNotification([RemoteMessage? message]) async {
  final context = Get.context;
  if (context == null) {
    // UI isn't ready yet (e.g. cold start) — nothing to refresh into.
    return;
  }

  Future<void> guard(Future<void> Function() run) async {
    try {
      await run();
    } catch (_) {
      // Ignore: a failed refresh should never crash notification handling.
    }
  }

  switch (_topicOf(message)) {
    case _Topic.spare:
      if (Get.isRegistered<EnginnerSpareController>()) {
        await guard(
          () => Get.find<EnginnerSpareController>().refreshSpareListing(context),
        );
      }
      break;
    case _Topic.service:
      if (Get.isRegistered<EnginnerserviceController>()) {
        await guard(
          () =>
              Get.find<EnginnerserviceController>().engineerServiceList(context),
        );
      }
      if (Get.isRegistered<ManagerServiceController>()) {
        await guard(
          () => Get.find<ManagerServiceController>().serviceList(context, null),
        );
      }
      if (Get.isRegistered<ServiceController>()) {
        await guard(
          () => Get.find<ServiceController>().serviceList(context),
        );
      }
      break;
    case _Topic.none:
      // Unknown topic and no matching keywords — don't fire needless fetches.
      break;
  }
}

enum _Topic { service, spare, none }

/// Resolves which section to refresh: explicit `data.topic` wins; otherwise we
/// sniff the text (spare-related words -> spare, service words -> service).
_Topic _topicOf(RemoteMessage? message) {
  if (message == null) return _Topic.none;

  final explicit = (message.data['topic'] ?? '').toString().toLowerCase().trim();
  switch (explicit) {
    case 'spare':
    case 'spares':
      return _Topic.spare;
    case 'service':
    case 'call':
    case 'pms':
    case 'escalation':
      return _Topic.service;
  }

  final text = <String?>[
    message.notification?.title,
    message.notification?.body,
    message.data['title']?.toString(),
    message.data['body']?.toString(),
  ].whereType<String>().join(' ').toLowerCase();

  if (text.contains('spare')) return _Topic.spare;
  if (text.contains('service') ||
      text.contains('assigned') ||
      text.contains('call') ||
      text.contains('escalat') ||
      text.contains('pms')) {
    return _Topic.service;
  }
  return _Topic.none;
}
