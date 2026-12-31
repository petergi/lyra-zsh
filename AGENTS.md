# Working on Lyra

Lyra is a standalone Zsh library. Keep it usable without the original
application, package manager or local configuration. Preserve the public
helper names and document changes to the examples and API in the README.

Run the [checks](README.md#development) from the checkout. Test interactive
changes with the sample data in a disposable terminal. Keep examples in
dry-run mode. Never point the tests at a user's real installer.

Bind only named Zsh functions that the application defines. Keep external data
out of callback names and clean plain text before styling it. Preserve terminal
restoration on normal exit, interruption and failure.
