import 'package:flutter/material.dart';

import 'delegate_row.dart';
import 'device_card.dart';

/// The devices of the Figma frame (`1:2360`), with the words of the app, until mini
/// phase 7.4 reads the real devices from the backend. The buttons do nothing yet.
List<Widget> sampleDeviceCards() {
  void nothing() {}
  return [
    DeviceCard(
      look: DeviceCardLook.shared,
      name: 'Living Room Sonos Arc',
      line: 'Connected · Playing Midnight City',
      delegates: [
        DelegateRow(
          name: 'Sara Chen',
          scopeText: 'Full playback + song choice',
          picture: const AssetImage(
            'assets/images/devices_delegate_sample.jpg',
          ),
          onRevoke: nothing,
        ),
      ],
    ),
    DeviceCard(
      look: DeviceCardLook.host,
      name: 'Maya’s Studio Monitors',
      line: 'Controlled by You (Host)',
      footnote: 'This device',
      onDelegate: nothing,
    ),
    DeviceCard(
      look: DeviceCardLook.standby,
      name: 'Kitchen HomePod',
      line: 'Last seen 3 days ago',
      onRemove: nothing,
    ),
  ];
}
