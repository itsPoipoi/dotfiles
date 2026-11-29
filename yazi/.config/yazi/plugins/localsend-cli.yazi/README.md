# localsend-cli.yazi

A [Yazi](https://yazi-rs.github.io) plugin to send files and directories to nearby devices
with [LocalSend](https://localsend.org), using `localsend-cli`.

- Sends the **selected** files and directories, or the **hovered** one if nothing is selected.
- Several files and directories go out in one transfer (no temporary copies).
- Pick the receiving device with localsend-cli's own picker (foreground), or name it and
  let the transfer run **in the background** as a Yazi task with a progress bar.
- A notification reports the result: sent, declined, error, or cancelled.

## Requirements

| Requirement | Notes |
|---|---|
| Yazi **26.9** or newer | Uses `ya.task` for background transfers and the File-object selection API. |
| LocalSend **1.19.0** or newer, with `localsend-cli` in `$PATH` | Uses `localsend-cli send [--to <alias\|ip>] <paths>...`. |

The receiving device must be running LocalSend (app or CLI) on the same network, and
must accept the transfer.

## Installation

With Yazi's package manager:

```sh
ya pkg add itsPoipoi/localsend-cli
```

Or manually: copy (or clone) this directory to `~/.config/yazi/plugins/localsend-cli.yazi`,
so the plugin is at `~/.config/yazi/plugins/localsend-cli.yazi/main.lua`.

## Keybindings

Add to `~/.config/yazi/keymap.toml`:

```toml
[mgr]
prepend_keymap = [
  { on = "<C-l>", run = "plugin localsend-cli",           desc = "Send via LocalSend" },
  { on = "<A-l>", run = "plugin localsend-cli -- --pick", desc = "Send via LocalSend to alias/IP" },
  # Optional: a fixed device
  # { on = "<C-L>", run = "plugin localsend-cli -- --to=MyPhone", desc = "Send to MyPhone" },
]
```

If your `keymap.toml` defines the full `keymap = [ ... ]` list instead of using
`prepend_keymap`, add the entries to that list.

## Usage

### Foreground: localsend-cli's device picker (`Ctrl+L`)

`plugin localsend-cli` (no arguments) hides Yazi and opens localsend-cli's interface:

- Choose a device with `1`-`9`, or `↑`/`↓` and `Enter`.
- `Esc` closes the picker without sending.
- Yazi comes back when the transfer ends.

### Background: known device (`Alt+L` or `--to`)

When the target device is known, the transfer runs as a Yazi task, so you can keep browsing:

- `plugin localsend-cli -- --to=<alias|ip>` sends to that device directly.
- `plugin localsend-cli -- --pick` asks for an alias or IP first. The prompt is pre-filled
  with the last device used in this Yazi session. Leave it empty to open the foreground
  picker instead.

In the task manager (`w` by default):

- The task is listed as **"LocalSend N items to <device>"**.
- Its progress bar shows bytes sent out of the total.
- localsend-cli's messages appear in the task's log.
- Cancel it like any other task (`x` by default). This stops localsend-cli.

The receiver still has to accept the transfer. The task waits until it does.

### Options

| Argument | Effect |
|---|---|
| *(none)* | Foreground: localsend-cli's interactive device picker. |
| `--to=<alias\|ip>` | Background: send to that device. |
| `--pick` | Prompt for an alias/IP, then send in the background. Empty: foreground picker. |
| `--fg` | With `--to` or `--pick`: run in the foreground instead of the background. |

### Notifications

| Outcome | Notification |
|---|---|
| Transfer completed | `Sent 2 files (30.0 MB, took 3s)` |
| Receiver declined | `Declined by <device>` |
| localsend-cli error | The error message, e.g. `Destination alias "Phone" was not discovered` |
| Picker closed / task cancelled | `LocalSend cancelled` |

## Notes and limitations

- **Only sends with a named device can run in the background.** localsend-cli's picker
  starts the transfer itself as soon as you choose a device, and draws its progress on
  the terminal. The plugin can't move that transfer to the background afterwards.
- **The result comes from localsend-cli's text output.** localsend-cli exits with code 0
  even when a transfer is cancelled, declined or fails, so the plugin reads lines like
  `S <device>: Sent ...`, `Declined` and `Error: ...`. A future localsend-cli version that
  rewords these messages may break the detection.
- **`--to` names a device, not just an address.** localsend-cli has to discover the device
  on the network first; an alias or IP that doesn't answer gives a "was not discovered" error.
- **The last-used device isn't saved.** It's kept only until Yazi is closed.
