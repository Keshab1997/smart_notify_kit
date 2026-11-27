import 'package:flutter/material.dart';

import '../models/notify_strings.dart';
import '../smart_notify_controller.dart';

/// Drop-in Material 3 settings tile for toggling a daily reminder ON/OFF and
/// picking the preferred reminder time.
class ReminderSettingsTile extends StatelessWidget {
  const ReminderSettingsTile({
    super.key,
    required this.controller,
    required this.reminderTitle,
    required this.reminderBody,
    this.strings = const NotifyStrings.en(),
    this.requestPermissionOnEnable = true,
  });

  final SmartNotifyController controller;
  final String reminderTitle;
  final String reminderBody;
  final NotifyStrings strings;
  final bool requestPermissionOnEnable;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final enabled = controller.isEnabled;
        final formattedTime = controller.dailyTime.format(context);
        return Card(
          margin: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(strings.reminderTileTitle),
                subtitle: Text(
                  enabled
                      ? '${strings.reminderEnabledSubtitle} $formattedTime'
                      : strings.reminderDisabledSubtitle,
                ),
                value: enabled,
                onChanged: (value) async {
                  if (!value) {
                    await controller.disableDailyReminder();
                    return;
                  }
                  if (requestPermissionOnEnable) {
                    final granted =
                        await controller.requestPermissionWithPrompt(
                      context,
                      strings: strings,
                    );
                    if (!granted) return;
                  }
                  await controller.scheduleDailyReminder(
                    title: reminderTitle,
                    body: reminderBody,
                  );
                },
              ),
              if (enabled) ...[
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(strings.changeTimeLabel),
                  trailing: Text(
                    formattedTime,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: controller.dailyTime,
                    );
                    if (picked != null) {
                      await controller.scheduleDailyReminder(
                        title: reminderTitle,
                        body: reminderBody,
                        time: picked,
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
