# Native Zsh interfaces for Lyra

The 0.2.0 release builds on v0.1.2. Keep the
existing full-screen menus, callbacks and keyboard shortcuts compatible.
The concepts build on the [tuish](https://github.com/alganet/tuish)
inspiration described in Lyra’s README. Write the implementation in Zsh
using Lyra’s existing event and frame APIs.

## 1. Inline selection

- [x] Add an opt-in inline display that leaves the selected plan in scrollback.
- [x] Limit drawing to its allocated lines. Handle resize, cancel and interrupts.
- [x] Provide a harmless example and test it in a disposable terminal.

## 2. Profile details

- [x] Give Lyra a way to compose independent, clipped text columns.
- [x] Use them for Orbit’s profile and starter details on wider terminals.
- [x] Keep the single-column view on small screens. Test width and navigation.

## 3. Responsive progress

- [x] Use Zsh event polling to update a progress display while checks run.
- [x] Accept keyboard cancellation while waiting. Stop only owned workers.
- [x] Check success, failure and interruption in a disposable terminal.

## 4. Acceptance

- [x] Document examples, keyboard behaviour and the limits of the UI.
- [x] Run Lyra’s native Zsh and terminal tests and ApogeeNvim’s manager tests.
- [x] Verify that the bundled runtime files match and no private data appears.
- [x] Keep the signed v0.1.2 tags unchanged.
