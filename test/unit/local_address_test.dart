import 'package:avalon_companion/features/table_mode/io/local_address.dart';
import 'package:flutter_test/flutter_test.dart';

/// The board tells phones one address, so picking the wrong interface makes the
/// room unreachable while every other part of the app still looks healthy. The
/// cases below are the names actually seen in the wild: Android's `wlan0`, a
/// hotspot's `ap0`/`swlan0`, a Windows desktop's `Wi-Fi`, and the virtual
/// adapters (VirtualBox, Hyper-V, a VPN) that must never win.
void main() {
  test('Wi-Fi interface names are recognised', () {
    for (final name in [
      'wlan0',
      'wlan1',
      'Wi-Fi',
      'wifi0',
      'ap0',
      'swlan0',
    ]) {
      expect(
        isWifiInterfaceName(name),
        isTrue,
        reason: '"$name" is a Wi-Fi interface.',
      );
    }
  });

  test('virtual, wired and cellular interfaces are not mistaken for Wi-Fi', () {
    for (final name in [
      'Ethernet',
      'Ethernet 2',
      'VirtualBox Host-Only Network',
      'vEthernet (Default Switch)',
      'Local Area Connection* 1',
      'rmnet_data0',
      'tun0',
      'lo',
    ]) {
      expect(
        isWifiInterfaceName(name),
        isFalse,
        reason: '"$name" must not be advertised as the Wi-Fi address.',
      );
    }
  });

  test('cellular interfaces are recognised, so a board never advertises one', () {
    for (final name in [
      'rmnet_data0',
      'rmnet_data2',
      'rmnet0',
      'ccmni0',
      'pdp0',
    ]) {
      expect(
        isCellularInterfaceName(name),
        isTrue,
        reason: '"$name" is a carrier link behind NAT.',
      );
    }
    for (final name in ['wlan0', 'ap0', 'eth0', 'rndis0', 'Wi-Fi']) {
      expect(
        isCellularInterfaceName(name),
        isFalse,
        reason: '"$name" is not cellular.',
      );
    }
  });
}
