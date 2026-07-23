import 'package:flutter/material.dart';
import 'package:flutter_hbb/common/hbbs/hbbs.dart';
import 'package:flutter_hbb/common/widgets/login.dart';
import 'package:flutter_hbb/common/widgets/peer_card.dart';
import 'package:flutter_hbb/common/widgets/peers_view.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/peer_tab_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';

import '../../common.dart';

const _fmsGreen = Color(0xFF37CF91);
const _fmsGold = Color(0xFFE3C177);
const _fmsInk = Color(0xFF07110D);
const _groupPalette = <String>[
  '#82E6B8',
  '#E3C177',
  '#7CC4FF',
  '#F2A65A',
  '#C69CFF',
  '#FF8D9B',
  '#68D4D0',
  '#A7C86F',
];

class MyGroup extends StatefulWidget {
  final EdgeInsets? menuPadding;

  const MyGroup({Key? key, this.menuPadding}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _MyGroupState();
}

class _MyGroupState extends State<MyGroup> {
  RxBool get isSelectedDeviceGroup => gFFI.groupModel.isSelectedDeviceGroup;
  RxString get selectedAccessibleItemName =>
      gFFI.groupModel.selectedAccessibleItemName;
  RxString get searchAccessibleItemNameText =>
      gFFI.groupModel.searchAccessibleItemNameText;

  final TextEditingController _directorySearchController =
      TextEditingController();
  late final Worker _directorySearchSync;

  @override
  void initState() {
    super.initState();
    _directorySearchController.text = searchAccessibleItemNameText.value;
    _directorySearchSync = ever<String>(searchAccessibleItemNameText, (value) {
      if (_directorySearchController.text == value) return;
      _directorySearchController.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    });
  }

  @override
  void dispose() {
    _directorySearchSync.dispose();
    _directorySearchController.dispose();
    super.dispose();
  }

  Color _groupColor(String value) {
    final normalized = value.replaceFirst('#', '');
    final parsed = int.tryParse(normalized, radix: 16);
    return parsed == null
        ? const Color(0xFF71857D)
        : Color(0xFF000000 | parsed);
  }

  DeviceGroupPayload? get _selectedGroup {
    if (!isSelectedDeviceGroup.value ||
        selectedAccessibleItemName.value.isEmpty) {
      return null;
    }
    return gFFI.groupModel.deviceGroups.firstWhereOrNull(
        (group) => group.name == selectedAccessibleItemName.value);
  }

  Iterable<Peer> get _selectedPeers {
    final selectedName = selectedAccessibleItemName.value;
    final groupSelected = isSelectedDeviceGroup.value;
    return gFFI.groupModel.peers.where((peer) {
      if (selectedName.isEmpty) return true;
      return groupSelected
          ? peer.device_group_name == selectedName
          : peer.loginName == selectedName;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!gFFI.userModel.isLogin) {
        return _buildLoginState();
      }
      if (gFFI.userModel.networkError.isNotEmpty) {
        return netWorkErrorWidget();
      }
      if (gFFI.groupModel.groupLoading.value && gFFI.groupModel.emtpy) {
        return const Center(child: CircularProgressIndicator());
      }
      return Column(
        children: [
          buildErrorBanner(
            context,
            loading: gFFI.groupModel.groupLoading,
            err: gFFI.groupModel.groupLoadError,
            retry: () => gFFI.groupModel.pull(force: true),
            close: () => gFFI.groupModel.groupLoadError.value = '',
          ),
          Expanded(
            child: Obx(() => stateGlobal.isPortrait.isTrue
                ? _buildPortrait()
                : _buildLandscape()),
          ),
        ],
      );
    });
  }

  Widget _buildLoginState() {
    return Center(
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(34),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _fmsGreen.withOpacity(.22)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.12),
              blurRadius: 36,
              offset: const Offset(0, 18),
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: _fmsGreen.withOpacity(.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.admin_panel_settings_outlined,
                  color: _fmsGreen, size: 30),
            ),
            const SizedBox(height: 22),
            Text(
              'FMSDesk Operations',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 9),
            Text(
              'Sign in with an approved FMSPOS account to search enrolled '
              'clients and access your authorized Computer Groups.',
              textAlign: TextAlign.center,
              style: TextStyle(
                height: 1.5,
                color: Theme.of(context).hintColor,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: loginDialog,
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Sign in to FMSDesk'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _fmsGreen,
                foregroundColor: _fmsInk,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLandscape() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 292, child: _buildDirectory()),
        const SizedBox(width: 14),
        Expanded(child: _buildWorkspace()),
      ],
    );
  }

  Widget _buildPortrait() {
    return Column(
      children: [
        SizedBox(height: 174, child: _buildCompactDirectory()),
        const SizedBox(height: 10),
        Expanded(child: _buildWorkspace(compact: true)),
      ],
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: Theme.of(context).dividerColor.withOpacity(.16)),
      ),
      child: child,
    );
  }

  Widget _buildDirectory() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDirectoryHeader(),
          _buildDirectorySearch(),
          Expanded(child: _buildDirectoryList()),
          _buildAccessFooter(),
        ],
      ),
    );
  }

  Widget _buildCompactDirectory() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDirectoryHeader(compact: true),
          Expanded(
            child: Obx(() {
              final groups = _filteredGroups().toList();
              return ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  SizedBox(width: 172, child: _buildAllComputersTile()),
                  ...groups.map((group) => SizedBox(
                        width: 190,
                        child: _buildGroupTile(group, compact: true),
                      )),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectoryHeader({bool compact = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, compact ? 14 : 20, 14, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_fmsGreen, Color(0xFF7BE7BA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: _fmsGreen.withOpacity(.2),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                )
              ],
            ),
            child: const Icon(Icons.dns_rounded, color: _fmsInk, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FMSDESK',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.titleLarge?.color,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  'CLIENT OPERATIONS',
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (gFFI.userModel.canCreateDeviceGroups.value)
            Tooltip(
              message: 'Create Computer Group',
              child: IconButton(
                onPressed: gFFI.groupModel.groupSaving.value
                    ? null
                    : () => _showGroupEditor(),
                icon: const Icon(Icons.add_rounded),
                color: _fmsGreen,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDirectorySearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: TextField(
        controller: _directorySearchController,
        onChanged: (value) {
          searchAccessibleItemNameText.value = value.trim();
        },
        decoration: InputDecoration(
          hintText: 'Find groups or technicians',
          hintStyle: const TextStyle(fontSize: 12),
          prefixIcon: const Icon(Icons.search_rounded, size: 19),
          suffixIcon: Obx(() => searchAccessibleItemNameText.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close_rounded, size: 17),
                  onPressed: () {
                    _directorySearchController.clear();
                    searchAccessibleItemNameText.value = '';
                  },
                )),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface.withOpacity(.62),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
            borderSide: BorderSide.none,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ).workaroundFreezeLinuxMint(),
    );
  }

  Iterable<DeviceGroupPayload> _filteredGroups() {
    final query = searchAccessibleItemNameText.value.toLowerCase();
    if (query.isEmpty) return gFFI.groupModel.deviceGroups;
    return gFFI.groupModel.deviceGroups.where((group) =>
        group.name.toLowerCase().contains(query) ||
        group.note.toLowerCase().contains(query));
  }

  Widget _buildDirectoryList() {
    return Obx(() {
      final groups = _filteredGroups().toList();
      final userItems = gFFI.groupModel.users.where((user) {
        final query = searchAccessibleItemNameText.value.toLowerCase();
        return query.isEmpty ||
            user.name.toLowerCase().contains(query) ||
            user.displayNameOrName.toLowerCase().contains(query);
      }).toList();
      return Scrollbar(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 14),
          children: [
            _sectionLabel('COMPUTER GROUPS', '${groups.length}'),
            _buildAllComputersTile(),
            ...groups.map(_buildGroupTile),
            if (userItems.isNotEmpty) ...[
              const SizedBox(height: 14),
              _sectionLabel('TECHNICIAN OWNERS', '${userItems.length}'),
              ...userItems.map(_buildUserTile),
            ],
          ],
        ),
      );
    });
  }

  Widget _sectionLabel(String label, String count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.25,
              ),
            ),
          ),
          Text(
            count,
            style: const TextStyle(
              color: _fmsGreen,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllComputersTile() {
    return Obx(() {
      final selected = selectedAccessibleItemName.value.isEmpty;
      final total = gFFI.groupModel.peers.length;
      return _directoryTile(
        selected: selected,
        color: _fmsGold,
        icon: Icons.grid_view_rounded,
        title: 'All computers',
        subtitle: 'Entire authorized scope',
        count: total,
        onTap: () {
          isSelectedDeviceGroup.value = true;
          selectedAccessibleItemName.value = '';
        },
      );
    });
  }

  Widget _buildGroupTile(DeviceGroupPayload group, {bool compact = false}) {
    return Obx(() {
      final selected = isSelectedDeviceGroup.value &&
          selectedAccessibleItemName.value == group.name;
      return _directoryTile(
        selected: selected,
        color: _groupColor(group.color),
        icon: Icons.folder_copy_outlined,
        title: group.name,
        subtitle: group.note.isEmpty
            ? '${group.accessLevel.toUpperCase()} ACCESS'
            : group.note,
        count: group.deviceCount,
        compact: compact,
        trailing: group.canManage
            ? PopupMenuButton<String>(
                tooltip: 'Manage ${group.name}',
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_horiz_rounded,
                    size: 18, color: Theme.of(context).hintColor),
                onSelected: (action) {
                  if (action == 'edit') _showGroupEditor(group: group);
                  if (action == 'archive') _confirmArchive(group);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.tune_rounded),
                      title: Text('Edit group'),
                    ),
                  ),
                  if (!group.systemGroup)
                    const PopupMenuItem(
                      value: 'archive',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.archive_outlined),
                        title: Text('Archive empty group'),
                      ),
                    ),
                ],
              )
            : null,
        onTap: () {
          isSelectedDeviceGroup.value = true;
          selectedAccessibleItemName.value = group.name;
        },
      );
    });
  }

  Widget _directoryTile({
    required bool selected,
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    required int count,
    required VoidCallback onTap,
    Widget? trailing,
    bool compact = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 0 : 5, right: compact ? 8 : 0),
      child: Material(
        color: selected ? color.withOpacity(.11) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: compact ? 68 : 62,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? color.withOpacity(.32) : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(selected ? .2 : .1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 8,
                          letterSpacing: subtitle.endsWith('ACCESS') ? .6 : 0,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  constraints: const BoxConstraints(minWidth: 25),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surface.withOpacity(.7),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? color : Theme.of(context).hintColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserTile(UserPayload user) {
    return Obx(() {
      final selected = !isSelectedDeviceGroup.value &&
          selectedAccessibleItemName.value == user.name;
      final isMe = user.name == gFFI.userModel.userName.value;
      final count = gFFI.groupModel.peers
          .where((peer) => peer.loginName == user.name)
          .length;
      return _directoryTile(
        selected: selected,
        color: str2color(user.name, 0xFF),
        icon: isMe ? Icons.person_rounded : Icons.person_outline_rounded,
        title: user.displayNameOrName,
        subtitle: isMe ? 'SIGNED-IN TECHNICIAN' : '@${user.name}',
        count: count,
        onTap: () {
          isSelectedDeviceGroup.value = false;
          selectedAccessibleItemName.value = user.name;
        },
      );
    });
  }

  Widget _buildAccessFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(.28),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: _fmsGreen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              gFFI.userModel.isAdmin.value
                  ? 'GLOBAL ADMINISTRATOR'
                  : gFFI.userModel.canManageDeviceGroups.value
                      ? 'DELEGATED GROUP MANAGER'
                      : 'AUTHORIZED TECHNICIAN',
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: .9,
              ),
            ),
          ),
          const Icon(Icons.verified_user_outlined, color: _fmsGreen, size: 15),
        ],
      ),
    );
  }

  Widget _buildWorkspace({bool compact = false}) {
    return Column(
      children: [
        _buildWorkspaceHeader(compact: compact),
        const SizedBox(height: 10),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: MyGroupPeerView(menuPadding: widget.menuPadding),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkspaceHeader({bool compact = false}) {
    return Obx(() {
      final group = _selectedGroup;
      final selectedName = selectedAccessibleItemName.value;
      final groupSelected = isSelectedDeviceGroup.value;
      final scopeLabel = selectedName.isEmpty
          ? 'All computers'
          : group?.name ??
              (groupSelected ? selectedName : 'Owned by $selectedName');
      final scopeDescription = selectedName.isEmpty
          ? 'Every enrolled remote client available to your account'
          : group?.note.isNotEmpty == true
              ? group!.note
              : groupSelected
                  ? 'Computer Group'
                  : 'Technician assignment';
      final peers = _selectedPeers.toList();
      final online = peers.where((peer) => peer.online == true).length;
      return _panel(
        child: Padding(
          padding: EdgeInsets.all(compact ? 13 : 17),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          scopeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 17 : 21,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          scopeDescription,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context).hintColor,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _metric('$online', 'ONLINE', _fmsGreen),
                  const SizedBox(width: 8),
                  _metric('${peers.length}', 'VISIBLE', _fmsGold),
                  if (group?.canManage == true) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Edit Computer Group',
                      child: IconButton(
                        onPressed: () => _showGroupEditor(group: group),
                        icon: const Icon(Icons.tune_rounded, size: 19),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _buildClientSearch()),
                  if (!compact) ...[
                    const SizedBox(width: 10),
                    _availabilityButton('all', 'All', Icons.apps_rounded),
                    const SizedBox(width: 5),
                    _availabilityButton('online', 'Online', Icons.bolt_rounded),
                    const SizedBox(width: 5),
                    _availabilityButton(
                        'offline', 'Offline', Icons.schedule_rounded),
                  ],
                ],
              ),
              if (compact) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                        child: _availabilityButton(
                            'all', 'All', Icons.apps_rounded)),
                    const SizedBox(width: 6),
                    Expanded(
                        child: _availabilityButton(
                            'online', 'Online', Icons.bolt_rounded)),
                    const SizedBox(width: 6),
                    Expanded(
                        child: _availabilityButton(
                            'offline', 'Offline', Icons.schedule_rounded)),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _metric(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(.075),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withOpacity(.14)),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.w800)),
          Text(label,
              style: TextStyle(
                  color: Theme.of(context).hintColor,
                  fontSize: 7,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .8)),
        ],
      ),
    );
  }

  Widget _buildClientSearch() {
    return TextField(
      controller: peerSearchTextController,
      onChanged: (value) => peerSearchText.value = value,
      decoration: InputDecoration(
        hintText: 'Search name, RustDesk ID, contact, group, owner, or notes',
        hintStyle: const TextStyle(fontSize: 11),
        prefixIcon: const Icon(Icons.manage_search_rounded, size: 20),
        suffixIcon: Obx(() => peerSearchText.isEmpty
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 17),
                onPressed: () {
                  peerSearchTextController.clear();
                  peerSearchText.value = '';
                },
              )),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface.withOpacity(.58),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderSide: BorderSide.none,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ).workaroundFreezeLinuxMint();
  }

  Widget _availabilityButton(String value, String label, IconData icon) {
    return Obx(() {
      final selected = gFFI.groupModel.selectedAvailability.value == value;
      return Material(
        color: selected
            ? _fmsGreen.withOpacity(.12)
            : Theme.of(context).colorScheme.surface.withOpacity(.45),
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => gFFI.groupModel.selectedAvailability.value = value,
          child: Container(
            height: 43,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                  color: selected
                      ? _fmsGreen.withOpacity(.32)
                      : Colors.transparent),
            ),
            child: Row(
              children: [
                Icon(icon,
                    size: 15,
                    color: selected ? _fmsGreen : Theme.of(context).hintColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: selected ? _fmsGreen : Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Future<void> _showGroupEditor({DeviceGroupPayload? group}) async {
    final nameController = TextEditingController(text: group?.name ?? '');
    final noteController = TextEditingController(text: group?.note ?? '');
    var selectedColor =
        _groupPalette.contains(group?.color) ? group!.color : _groupPalette[0];
    String error = '';
    bool saving = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> save() async {
            final name = nameController.text.trim();
            if (name.isEmpty || name.length > 80) {
              setDialogState(() =>
                  error = 'Enter a Computer Group name under 80 characters.');
              return;
            }
            setDialogState(() {
              saving = true;
              error = '';
            });
            try {
              if (group == null) {
                await gFFI.groupModel.createDeviceGroup(
                    name: name,
                    note: noteController.text.trim(),
                    color: selectedColor);
              } else {
                await gFFI.groupModel.updateDeviceGroup(group,
                    name: name,
                    note: noteController.text.trim(),
                    color: selectedColor);
              }
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              showToast(group == null
                  ? 'Computer Group created'
                  : 'Computer Group updated');
            } catch (exception) {
              setDialogState(() {
                saving = false;
                error = exception.toString();
              });
            }
          }

          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            titlePadding: const EdgeInsets.fromLTRB(24, 22, 18, 0),
            contentPadding: const EdgeInsets.fromLTRB(24, 18, 24, 4),
            actionsPadding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            title: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _groupColor(selectedColor).withOpacity(.13),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(Icons.folder_copy_outlined,
                      color: _groupColor(selectedColor), size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(group == null
                          ? 'New Computer Group'
                          : 'Edit Computer Group'),
                      const SizedBox(height: 3),
                      Text(
                        group == null
                            ? 'Your account receives Manage access automatically'
                            : '${group.accessLevel.toUpperCase()} ACCESS',
                        style: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 470,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    enabled: !saving && group?.systemGroup != true,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Group name',
                      hintText: 'Example: Northeast Stores',
                    ),
                    onSubmitted: (_) {
                      if (!saving) save();
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteController,
                    enabled: !saving,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Operational description',
                      hintText: 'Locations, escalation tier, or support window',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'IDENTITY COLOR',
                    style: TextStyle(
                      color: Theme.of(context).hintColor,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: _groupPalette.map((color) {
                      final selected = selectedColor == color;
                      return InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: saving
                            ? null
                            : () => setDialogState(() => selectedColor = color),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: _groupColor(color),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.color ??
                                      Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: selected
                              ? const Icon(Icons.check_rounded,
                                  size: 16, color: _fmsInk)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  if (error.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.withOpacity(.2)),
                      ),
                      child: Text(error,
                          style:
                              const TextStyle(color: Colors.red, fontSize: 11)),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    saving ? null : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: saving ? null : save,
                icon: saving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded, size: 17),
                label: Text(group == null ? 'Create group' : 'Save changes'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _fmsGreen,
                  foregroundColor: _fmsInk,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          );
        },
      ),
    );
    nameController.dispose();
    noteController.dispose();
  }

  Future<void> _confirmArchive(DeviceGroupPayload group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Archive Computer Group?'),
        content: Text(
          group.deviceCount == 0
              ? '${group.name} will disappear from FMSDesk. Its audit history remains available.'
              : '${group.name} still contains ${group.deviceCount} clients. Move them before archiving.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: group.deviceCount == 0
                ? () => Navigator.of(dialogContext).pop(true)
                : null,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Archive group'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await gFFI.groupModel.archiveDeviceGroup(group);
      showToast('Computer Group archived');
    } catch (exception) {
      showToast(exception.toString());
    }
  }
}

class MyGroupPeerView extends BasePeersView {
  MyGroupPeerView(
      {Key? key, EdgeInsets? menuPadding, ScrollController? scrollController})
      : super(
          key: key,
          peerTabIndex: PeerTabIndex.group,
          peerFilter: filter,
          peerCardBuilder: (peer) =>
              MyGroupPeerCard(peer: peer, menuPadding: menuPadding),
        );

  static bool filter(Peer peer) {
    final model = gFFI.groupModel;
    final availability = model.selectedAvailability.value;
    if (availability == 'online' && peer.online != true) return false;
    if (availability == 'offline' && peer.online == true) return false;
    if (model.selectedAccessibleItemName.isNotEmpty) {
      if (model.isSelectedDeviceGroup.value) {
        return model.selectedAccessibleItemName.value == peer.device_group_name;
      }
      return model.selectedAccessibleItemName.value == peer.loginName;
    }
    return true;
  }
}
