import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/hbbs/hbbs.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/peer_tab_model.dart';
import 'package:flutter_test/flutter_test.dart';

Peer _peer({
  required String id,
  required String hostname,
  required String group,
  required String owner,
  String alias = '',
  String username = '',
  String note = '',
  List<dynamic> tags = const [],
}) {
  return Peer(
    id: id,
    hash: '',
    password: '',
    username: username,
    hostname: hostname,
    platform: 'Windows',
    alias: alias,
    tags: tags,
    forceAlwaysRelay: false,
    rdpPort: '',
    rdpUsername: '',
    loginName: owner,
    device_group_name: group,
    note: note,
  );
}

void main() {
  test('native login capabilities are backward-compatible and explicit', () {
    final manager = UserPayload.fromJson({
      'name': 'manager',
      'display_name': 'Operations Manager',
      'status': 1,
      'is_admin': false,
      'can_manage_device_groups': true,
      'can_create_device_groups': true,
    });
    final legacyUser = UserPayload.fromJson({
      'name': 'technician',
      'status': 1,
    });

    expect(manager.isAdmin, isFalse);
    expect(manager.canManageDeviceGroups, isTrue);
    expect(manager.canCreateDeviceGroups, isTrue);
    expect(legacyUser.canManageDeviceGroups, isFalse);
    expect(legacyUser.canCreateDeviceGroups, isFalse);
  });

  test('computer-group payload accepts rich and stock server responses', () {
    final managed = DeviceGroupPayload.fromJson({
      'guid': 'grp-retail',
      'name': 'Retail Stores',
      'note': 'Front-of-house systems',
      'color': '#37CF91',
      'device_count': 18,
      'access_level': 'manage',
      'can_manage': true,
      'system_group': false,
    });
    final stock = DeviceGroupPayload.fromJson({'name': 'Legacy'});

    expect(managed.guid, 'grp-retail');
    expect(managed.deviceCount, 18);
    expect(managed.canManage, isTrue);
    expect(managed.toGroupCacheJson()['access_level'], 'manage');
    expect(stock.name, 'Legacy');
    expect(stock.color, '#71857D');
    expect(stock.canManage, isFalse);
  });

  test('remote-client owner filters use the assigned technician username', () {
    final peer = PeerPayload.toPeer(PeerPayload.fromJson({
      'id': '778899001',
      'info': {
        'username': 'Store Manager',
        'os': 'Windows',
        'device_name': 'Front Counter',
      },
      'user': 'assigned-user-id',
      'user_name': 'tier.two',
      'device_group_name': 'Northeast Stores',
      'note': 'Primary register',
      'tags': ['priority', 'windows'],
    }));

    expect(peer.loginName, 'tier.two');
    expect(peer.hostname, 'Front Counter');
    expect(peer.device_group_name, 'Northeast Stores');
    expect(peer.note, 'Primary register');
    expect(peer.tags, ['priority', 'windows']);
  });

  test('group search matches every token across client metadata', () async {
    final peer = _peer(
      id: '414637101',
      hostname: 'POS-REGISTER-07',
      group: 'Downtown Retail',
      owner: 'min@fmspos.com',
      alias: 'Front counter',
      username: 'cashier',
      note: 'Store 12 primary lane',
      tags: ['windows', 'priority'],
    );

    expect(
      await matchPeer('downtown register', peer, PeerTabIndex.group),
      isTrue,
    );
    expect(
      await matchPeer('store priority', peer, PeerTabIndex.group),
      isTrue,
    );
    expect(
      await matchPeer('414637 min@fmspos', peer, PeerTabIndex.group),
      isTrue,
    );
    expect(
      await matchPeer('downtown warehouse', peer, PeerTabIndex.group),
      isFalse,
    );
  });
}
