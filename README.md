# Lyra

Build keyboard-driven menus, checklists and health reports in Zsh.

Lyra runs in Zsh on macOS and Linux. The sample checklist uses fictional
tool statuses so you can try the keyboard controls and review a plan
without installing anything.

![Lyra checklist with Search and Python selected and Neovim already installed](docs/checklist.svg)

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

### Keep the plan in your terminal

Run the checklist inline to leave the final installation plan in your
terminal history. Press **Enter** to preview the recommended choices, or
choose **Choose what to install** to edit the selection. Press **q** to
cancel. The default menu still uses the full screen.

```sh
./examples/checklist.zsh --inline
```

Try the sample report with a short delay. Press **q** while it is
checking to cancel, or wait two seconds for the results.

```sh
./examples/doctor.sh --demo
```

## Use Lyra in a script

Keep the library together in a directory. Source [lyra.zsh](lyra.zsh) from
a dedicated Zsh script. The examples locate the library relative to their
own files so the caller can launch them from another working directory.

Lyra defines global variables, functions, terminal modes and signal handlers.
Run it in a separate process. Avoid sourcing it into your interactive shell.
Use a UTF-8 terminal. The UI uses the Zsh modules `zsh/langinfo` and
`zsh/zselect` and the system `stty` command. The optional `limit` helper
uses Perl to time a single external command. It does not manage descendants.
Use `builtin limit` for Zsh’s resource limits inside these scripts.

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

For a task, pass `add` a selection of
`0` or `1`. Only `missing` and `optional` rows can be selected. Canceling a
custom selection restores the previous choices.

Use `mode=check` for status, `mode=menu` for interactive review or `mode=all`
for unattended operation on the current selection. The default is a dry
run. For real changes, set `dry=false`, define `install_chosen` and use
`wants` to check each task. Interactive installs require an explicit yes.
Unattended operation skips the confirmation. A failed task makes the run
fail. Keep the directory in `here` under your application's control. The
health action runs its `doctor.sh`.

Pass `inline` to `run_setup` for the inline checklist. The picker uses at
most seven visible item rows and scrolls as you move. Its own rows are
cleared before the plan is printed. Avoid writing other output to the
same terminal while the picker is active.

### Reports

Define a list of sections and a check function per section. Use unique
identifiers made of ASCII letters, digits and underscores, starting with a
letter or underscore. See [the sample report](examples/doctor.sh).

Each function should call `good`, `note` or `bad` at least once, then return
success when it has finished reporting. Reserve standard output for these
helpers. Notes alone leave the report successful. A failed check, missing
result or malformed line fails the report. Use `brief=true` to hide passing
items. The report waits for its own checks and keeps their original order.

When input and output are terminals, **q** cancels a report. Cancellation
returns 130 and stops the report’s direct workers. A check that launches
detached programs must manage those programs itself. Redirected input
is left alone. A non-interactive report does not need a terminal.

### Custom screens

**Upgrading from 0.1.0** — `bind` now takes the name of a Zsh function
defined before the binding. Move inline shell actions into functions.
The callback can read `event` and the calling menu’s local variables.
[The checklist](checklist.zsh) shows how to handle several keys with
one callback. Use `leave` to end the screen.

Check the return value of `open_screen` before reading keys. Always pair
it with `close_screen` on normal exit, cancellation and signals. Treat
callback names, code and styled frames as application-controlled. For
text from files or user input, call `lyra_text` and use the plain result
in `REPLY` before applying colours. The `fit` helper does this automatically.

Call `open_screen inline` for a custom inline screen. The default
`open_screen` uses the alternate screen. Pair both with `close_screen`.

Use `columns_row` inside a box to add two plain text cells. Pass the left
text, right text, left width and an optional selection flag of `1` for the
left cell. The divider occupies one column. The right cell takes the
remaining width. Both cells are clipped and padded before styling. Use a
visible marker such as ❯ for terminals without colour.

See the [implementation checklist](docs/ROADMAP.md) for the scope and
test criteria for these features.

## Security

Read the [security policy](SECURITY.md) for the trust assumptions and
private reporting instructions.

## Development

```sh
./tests/run.zsh
zsh -f tests/security.zsh
```

The checks cover syntax, text width, protected rows, group selection,
non-interactive output and report exit codes. The security checks also
exercise 300 generated text samples and 1,000 selection steps. Try the
sample menu in a terminal after changing rendering or keyboard handling.

The interactive test uses Python 3 and a disposable terminal. It verifies
selection, cancellation, confirmation, signal handling and resizing.

```sh
python3 tests/terminal.py
python3 -B tests/progress.py
```

The checks passed with Zsh 5.9 on Apple Silicon macOS, Debian Linux and
[Ubuntu 24.04 under WSL2](https://github.com/petergi/lyra-zsh/actions/runs/52912406990).
The menus respect NO_COLOR. Run the [WSL2 workflow](.github/workflows/wsl.yml)
on demand to repeat the terminal and safety tests on a fresh machine.

## Release status

Lyra 0.2.0 is the first release outside preview. The signed tag is unchanged.
ApogeeNvim and Orbit use the same Zsh runtime. The full-screen and inline
menus, clipped columns, keyboard cancellation and terminal restoration
are covered by the checks above. Pin the release when bundling it with
another application.

## Licence

Lyra 0.2.0 is distributed under the [GNU GPL version 3](LICENSE)
(`GPL-3.0-only`). The [VERSION](VERSION) file records the bundled version.

## Origins

Lyra grew out of the installer and health checks in my dotfiles.
[tuish](https://github.com/alganet/tuish) inspired its named keyboard
events, buffered drawing and approach to keeping menus responsive while
a key is held. Lyra uses Zsh to build grouped checklists and run health
checks in parallel.
