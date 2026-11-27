import 'dart:io';

/// The address the board tells phones to use.
///
/// No Android Wi-Fi API is involved: `NetworkInterface.list` is the SDK, needs
/// no permission, and answers the only question that matters — "which of my
/// addresses can another device on this network reach?".
///
/// Returns null when the device has no address the table could reach — on no
/// network at all, or only on the mobile network, whose addresses sit behind
/// the carrier's NAT. The board then keeps the last address it had rather than
/// printing one nobody can connect to.
Future<String?> findLocalIpv4() async {
  final List<NetworkInterface> interfaces;
  try {
    interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );
  } on Object {
    return null;
  }

  // Wi-Fi first: on Android that is `wlan0`, and it is the interface a phone at
  // the table can actually reach. A hotspot may present as `ap0` or `swlan0`.
  for (final interface in interfaces) {
    if (isWifiInterfaceName(interface.name)) {
      final address = _firstUsable(interface);
      if (address != null) return address;
    }
  }

  // Anything else that is not the loopback or the mobile network: USB
  // tethering, Ethernet, a desktop machine running the probe. Cellular links
  // are skipped because their addresses sit behind the carrier's NAT — a phone
  // at the table can never reach one, and after a Wi-Fi drop the board would
  // print an address that looks plausible and connects to nothing.
  for (final interface in interfaces) {
    if (interface.name.startsWith('lo')) continue;
    if (isCellularInterfaceName(interface.name)) continue;
    final address = _firstUsable(interface);
    if (address != null) return address;
  }

  return null;
}

/// Whether an interface name is a Wi-Fi one.
///
/// Android names it `wlan0`, a hotspot may present as `ap0` or `swlan0`, and a
/// Windows machine running the probe names it `Wi-Fi` — which is why the marker
/// list is not just "wlan". Without the Windows spelling, a desktop with a
/// VirtualBox or Hyper-V adapter advertises that adapter's address instead, and
/// no phone on the real network can reach the room.
bool isWifiInterfaceName(String name) {
  final lower = name.toLowerCase();
  return lower.contains('wlan') ||
      lower.contains('wi-fi') ||
      lower.contains('wifi') ||
      lower.startsWith('ap') ||
      lower.contains('swlan');
}

/// Whether an interface is the mobile network's.
///
/// Android names cellular links `rmnet0`, `rmnet_data2`, `ccmni0`, `pdp0`.
/// Their addresses sit behind the carrier's NAT, so no phone at the table can
/// reach one. Seen on the A36: with Wi-Fi off, the board published
/// `6.0.108.178:8787` from `rmnet_data2` — an address that looks like a LAN
/// address and connects to nothing.
bool isCellularInterfaceName(String name) {
  final lower = name.toLowerCase();
  return lower.startsWith('rmnet') ||
      lower.startsWith('ccmni') ||
      lower.startsWith('pdp');
}

String? _firstUsable(NetworkInterface interface) {
  for (final address in interface.addresses) {
    if (address.isLoopback) continue;
    if (address.type != InternetAddressType.IPv4) continue;
    return address.address;
  }
  return null;
}
