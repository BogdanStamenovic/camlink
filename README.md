# camlink

camlink cuts or restores archserver's link to the room camera with one command: `camlink off`, `camlink on`, `camlink status`.

## How it works

`off` does two independent things, so either alone would keep the camera unreachable:

1. **Stops and disables the units that use the camera**: `roomsight-analyze.timer`, `roomsight-capture.service` and `camhub-go2rtc.service`. go2rtc is the only process on archserver that connects to the camera; roomsight goes through it. Disabled, they stay off across a reboot.
2. **Adds a firewall drop.** An nftables table of its own (`inet camlink`) drops every packet from this machine to the camera's IP, so nothing else can reach it either: a new service, a script, a curl.

Before stopping anything, `off` records which units were enabled and running. `on` removes the table and restores exactly that state, starting the camera process first and then its consumers. A second `off` does not overwrite the record.

Choices that may look odd:
- **Its own nftables table.** Adding or deleting `inet camlink` cannot disturb Docker's or anyone else's rules. `nftables.service` is disabled on archserver, so the table does **not** survive a reboot. The disabled units are what keep the link off after a reboot.
- **No daemon, no state beyond one file** (`~/.local/state/camlink/units-before-off`).

## Install

```sh
ownbox install camlink
```

Setup checks that `nft` and passwordless `sudo` for it are available. It links the `camlink` command and writes `~/.config/camlink/config` with the defaults when the file is missing. Update keeps the config. Remove deletes the command and leaves the link as it is: if it is off, it stays off until you run `camlink on` (or delete the table by hand).

## Usage

| Command | |
|---|---|
| `camlink off` | Cut the link and print the status |
| `camlink on` | Restore what was running before `off` |
| `camlink status` | Firewall block (and packets dropped), unit states, and whether the camera answers ping |
| `camlink off --dry-run` / `on --dry-run` | Print the steps without doing them |

Exit codes: 0 ok, 1 a step failed, 2 usage.

Config, `~/.config/camlink/config` (shell syntax):

| Key | Default | |
|---|---|---|
| `CAM_IP` | `192.168.1.117` | Camera address to block |
| `UNITS` | the three units above | User units to stop, consumers first |

## Limitations

- **Only archserver's link.** The camera still reaches the Wansview/AJCloud cloud through the router, and the phone app still works. Cutting that needs a router rule or pulling the plug.
- **By IP.** If the camera gets a new DHCP address, the firewall rule misses it. The disabled units still keep roomsight and go2rtc away, but update `CAM_IP` too.
- **The firewall part needs passwordless sudo for `nft`.** Without it, `off` still stops the units, and reports the firewall step as failed (exit 1).
- **Tested** 2026-12-10: off/on/idempotent off against a dummy unit and a documentation IP (192.0.2.1), and `off` for real on the camera (verified: no connections, RTSP connect dropped, go2rtc down). The real `on` has not been run, because the link was asked to stay off.
