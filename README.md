# intel-habana-gaudi-dashboard-top

A **btop-style** live dashboard for **Intel Gaudi / Habana** accelerators — works on every Gaudi system out of the box.

Two pieces:

- **`hl-top`** — a fancy standalone monitor for the AIPs on your box. Rounded box-drawing frames, gradient utilization / memory / power bars, per-AIP utilization sparklines, and an aggregate header. Pure Python + stdlib, no pip install, no curses dance — drop the file on the system and run it.
- **`gaudi-dash`** — a multi-pane `tmux` dashboard that puts `hl-top` on top and pairs it with **btop** + **htop** below for full-system visibility.

```
┌──────────────────────────────────────────────────────────────────────────┐
│ GAUDI  8× HL-325       util  72.4%   mem 412.3/1024G   pwr 5840W/6800W   │
├──────────────────────────────────┬───────────────────────────────────────┤
│ ╭─ AIP 0 ──── HL-325  1600MHz ─╮ │ ╭─ AIP 1 ──── HL-325  1600MHz ─╮     │
│ │ Util  ████████████████░░  78%│ │ │ Util  ███████████░░░░░░░  61%│     │
│ │ Mem   ██████████░░░░░░░  52%│ │ │ Mem   ███████░░░░░░░░░░░  38%│     │
│ │ Pwr   █████████████░░░░ 760W│ │ │ Pwr   █████████░░░░░░░░░ 612W│     │
│ │ Temp 58°C  util ▃▄▅▆▇█▇▇▆▆▅▆│ │ │ Temp 54°C  util ▂▃▅▆▆▇▆▅▅▆▆▅│     │
│ ╰──────────────────────────────╯ │ ╰──────────────────────────────╯     │
│              ... (one card per AIP, 2-column auto layout)                │
├──────────────────────────────────┴───────────────────────────────────────┤
│            btop                  │              htop                     │
└──────────────────────────────────┴───────────────────────────────────────┘
```

## Why

`hl-smi` is great for one-off queries, and `hl-smi -l 1` works as a continuous monitor — but it's a wall of monospace numbers. `nvtop` exists for NVIDIA cards; nothing comparable shipped for Gaudi. This is that, with the polish of `btop` carried over to AIPs.

## Install (one-liner)

```bash
curl -fsSL https://raw.githubusercontent.com/YpS-YpS/intel-habana-gaudi-dashboard-top/main/install.sh | bash
```

The installer:

- Detects your distro's package manager (apt / dnf / yum / zypper / pacman) and installs `tmux`, `btop`, `htop` if any are missing.
- Verifies `hl-smi` is on PATH (warns loudly otherwise — you need the Habana driver installed for hl-top to do anything).
- Installs `hl-top` and `gaudi-dash` to `~/.local/bin` (no sudo required).
- Adds `~/.local/bin` to your `PATH` in `~/.bashrc` / `~/.zshrc` if it isn't already.

### Install flags

```
./install.sh --prefix /opt/gaudi/bin   # custom location
./install.sh --system                  # /usr/local/bin (uses sudo)
./install.sh --no-deps                 # don't try to install tmux/btop/htop
./install.sh --no-path                 # don't touch shell rc files
```

### From a clone

```bash
git clone https://github.com/YpS-YpS/intel-habana-gaudi-dashboard-top.git
cd intel-habana-gaudi-dashboard-top
./install.sh
```

## Usage

```bash
gaudi-dash         # create or attach to the dashboard
gaudi-dash kill    # tear it down

hl-top             # standalone AIP monitor
```

Inside the tmux dashboard:

| Keys           | Action                                  |
| -------------- | --------------------------------------- |
| `Ctrl-b d`     | detach (session keeps running)          |
| `Ctrl-b o`     | cycle panes                             |
| `Ctrl-b ←/→/↑/↓` | move between panes                    |
| `Ctrl-b z`     | zoom current pane (toggle)              |
| `Ctrl-b [`     | scroll mode (`q` to exit)               |

Inside `hl-top`:

| Keys          | Action  |
| ------------- | ------- |
| `q` / `Ctrl-C` | quit   |

## Requirements

- **Habana / Intel Gaudi driver** providing `hl-smi` (Gaudi1 / Gaudi2 / Gaudi3 all supported).
- **Python 3.8+** (uses stdlib only — no pip install).
- **tmux**, **btop**, **htop** for the full `gaudi-dash` layout (the installer handles these).
- A terminal with **truecolor** for the prettiest gradients (`COLORTERM=truecolor`). Falls back to 256-color otherwise.

## Compatibility notes

- `hl-top` uses `hl-smi -Q ... -f csv,noheader,nounits`. Older driver builds may not recognise every field — the script auto-detects and falls back to a minimal core set (`index`, `name`, `temperature.aip`, `utilization.aip`, `memory.used`, `memory.total`, `power.draw`).
- TDP is read from `power.max` when available; otherwise the script uses a per-product default (HL-325/335 → 900W, HL-225/205 → 600W).

## Uninstall

```bash
./uninstall.sh                # removes from ~/.local/bin
./uninstall.sh --system       # removes from /usr/local/bin (uses sudo)
```

## Contributing

PRs welcome — bug reports, additional fields, alternative layouts, themes. Keep it stdlib-only on the Python side, and keep the installer dependency-light (POSIX bash, no python required for install).

## Author

**Satyajit Bhuyan** &nbsp;·&nbsp; <satyajit.bhuyan@intel.com> &nbsp;·&nbsp; [@YpS-YpS](https://github.com/YpS-YpS)

## License

[MIT](LICENSE) — do whatever you want, no warranty.
