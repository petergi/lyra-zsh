# Lyra

Build keyboard-driven menus, checklists and health reports in Zsh.

Lyra bundles the drawing and input code that a terminal setup script needs.
The example below works with the standard Zsh on macOS. It uses sample data
and shows a plan without installing anything.

```text
  ╭─ Choose what to install ───────────────────────── 2 chosen ─╮
  │ Editor                         1 of 2                      │
  │   ✓ Neovim                     Text editor                 │
  │   ● Search                     Project search              │
  │ Languages                      0 of 3                      │
  │   ● Python                     Interpreter and debugger    │
  │   ○ Rust                       Compiler and formatter      │
  │   ○ Go                         Compiler and debugger       │
  ╰────────────────────────────────────────────────────────────╯
```

## Try it

From the repository root, start the [sample checklist](examples/checklist.zsh).

```sh
./examples/checklist.zsh
```

Select **Choose what to install**. Move with the arrows or **j** and **k**.
Press **Space** on a heading to toggle a group, or on a single row to
change just that item. **a** selects all eligible rows and **n** clears them.
Press **Enter** to review the plan or **q** to go back.

To see the default plan or the [sample report](examples/doctor.sh) directly,
run either demo from the same directory.

```sh
./examples/checklist.zsh --all
./examples/doctor.sh
```

## Use Lyra in a script

Keep the library together in a directory. Source [lyra.zsh](lyra.zsh) from
a dedicated Zsh script. The examples locate the library relative to their
own files so the caller can launch them from another working directory.

Lyra defines global variables, functions, terminal modes and signal handlers.
Run it in a separate process. Avoid sourcing it into your interactive shell.
Use a UTF-8 terminal. The UI uses the Zsh modules `zsh/langinfo` and
`zsh/zselect` and the system `stty` command. The optional `limit` helper
in the reporting module also uses Perl.

| Module | What it provides |
| --- | --- |
| [ui.zsh](ui.zsh) | Frames, boxes, progress bars, key events and scrolling |
| [checklist.zsh](checklist.zsh) | Group selection, protected rows and review |
| [report.zsh](report.zsh) | Concurrent checks, totals and suggested fixes |

The loader imports all three modules. For a smaller script, load the
drawing module first and then just the component you need.

### Checklist

Use the example as a starting point. Populate the rows before calling
`run_setup`. Start each group with a heading. Use these states to describe
what the user can choose.

| State | Behaviour |
| --- | --- |
| `ok` | Already present. Protected from selection. |
| `missing` | Preselected when added with `add_task`. |
| `optional` | Available to select. Pass zero for the initial selection. |
| `blocked` | An existing item is in the way. Protected from selection. |

Keep `dry=true` while developing. For a real installer, define
`install_chosen` and use `wants` to check each task. Only the caller
implements changes. The menu's health action runs `doctor.sh` from the
directory held in `here`. Keep that path under the application's control.

### Reports

Define a list of sections and a check function per section. Use `good`,
`note` and `bad` for results. A failing check should explain how to fix
the problem. Keep messages on one line and omit the pipe character.
The report returns status 1 for failures. Notes alone leave the status at 0.

### Custom screens

Use fixed, trusted action strings for key bindings. The event loop interprets
these strings as shell code. Keep user input in data variables and never
insert it directly into an action string.

## Development

```sh
./tests/run.zsh
```

The checks cover syntax, text width, protected rows, group selection,
non-interactive output and report exit codes. Also exercise the sample
menu in a terminal when changing rendering or keyboard handling.

The interactive test uses Python 3 and a disposable terminal. It verifies
selection, cancellation and redrawing after a window resize.

```sh
python3 tests/terminal.py
```

Tested on Apple Silicon macOS and Debian Linux with Zsh 5.9. The menus
respect NO_COLOR. Windows Subsystem for Linux still needs a native run.

## Licence

Lyra 0.1.0 is distributed under the [GNU GPL version 3](LICENSE)
(`GPL-3.0-only`). The [VERSION](VERSION) file records the bundled version.

The screen and event design draws inspiration from
[tuish](https://github.com/alganet/tuish).
