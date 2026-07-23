# FMSDesk technician client

FMSDesk is the FMSPOS controlling-side technician client built from RustDesk
1.4.9. It preserves RustDesk's wire protocol and native remote-control engine,
while adding an FMSPOS-native Computer Group workspace and a scoped management
API.

The fork is pinned to upstream commit:

```text
6c578292e8ebbbec708b76986ba8c4bc7c509747
```

Remote endpoints do not need this fork. They can continue to run the official
RustDesk 1.4.9 client configured for `sos.fmspos.com`.

## Product boundary

- FMSDesk is for approved technicians, managers, and administrators.
- The server remains authoritative for visibility and mutation permissions.
- A modified client cannot grant itself access; every group write is checked
  again by the server.
- Internal RustDesk crate, FFI, and protocol identifiers remain unchanged for
  compatibility and maintainable upstream rebases.
- Existing `rustdesk://` launch links remain registered and accepted; the
  protocol is deliberately not renamed as part of the visible FMSDesk brand.
- Fresh installs default to `sos.fmspos.com`, its HTTPS account API, and its
  public identity key. These are defaults rather than hard locks so the
  documented local break-glass server can still be activated during an outage.
- Fresh FMSDesk profiles open directly into the Computer Groups workspace;
  an existing technician's saved tab preference is respected.
- No technician credential or unattended-access password is compiled into the
  application.
- The runtime application identity, desktop title, macOS bundle identity,
  installer metadata, and release artifacts are branded FMSDesk.

## Permission contract

| Operation | Administrator | Manager with `Manage` | Technician |
| --- | --- | --- | --- |
| View an authorized group | Yes | Yes | Yes |
| Create a group | Yes | Yes; creator receives `Manage` | No |
| Edit/archive a group | Yes | Only managed groups | No |
| Move grouped clients | Yes | `Manage` on source and destination | No |
| Move an unassigned client | Yes | `Manage` on destination | No |
| Return a client to Unassigned | Yes | `Manage` on source | No |

Non-empty groups cannot be archived. System groups cannot be renamed or
archived. Every mutation is written to the FMSPOS audit log.

## Technician experience

- Responsive Computer Group directory and an `All computers` workspace.
- Online/offline filtering with live counts.
- AND-token search across RustDesk ID, alias, hostname, username, owner, group,
  notes, and tags.
- Premium client cards with platform, presence, group, and identity hierarchy.
- Group create/edit/archive dialogs with descriptions and a consistent color
  palette.
- Permission-aware move and unassign actions directly on client cards.
- Backward-compatible parsing of the stock RustDesk group response.

## Verification

The release workflow uses Rust 1.75, Flutter 3.24.5, and a Rust bridge generated
with Flutter 3.22.3, matching upstream's pinned toolchain.

```bash
cd flutter
flutter pub get
dart analyze \
  lib/common/hbbs/hbbs.dart \
  lib/common/widgets/my_group.dart \
  lib/common/widgets/peer_card.dart \
  lib/common/widgets/peer_tab_page.dart \
  lib/common/widgets/peers_view.dart \
  lib/models/group_model.dart \
  lib/models/peer_model.dart \
  lib/models/user_model.dart \
  lib/utils/http_service.dart
flutter test test/fmsdesk_group_workspace_test.dart
```

The full desktop build continues to use `.github/workflows/flutter-build.yml`.
Windows and macOS artifacts are emitted as `FMSDesk-*`; the executable's
internal RustDesk name is retained where upstream packaging depends on it.

## Server endpoints

The client uses the authenticated native API beneath the configured API server:

```text
GET    /api/device-groups
POST   /api/device-groups
PATCH  /api/device-groups/{group_id}
DELETE /api/device-groups/{group_id}
POST   /api/device-groups/{group_id}
DELETE /api/device-groups/{group_id}/devices
```

The existing `/api/device-group/accessible`, `/api/peers`, and `/api/users`
responses remain compatible with stock RustDesk clients.
