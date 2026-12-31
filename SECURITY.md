# Lyra security policy

## Report a vulnerability privately

Use [GitHub’s private reporting form](https://github.com/petergi/lyra-zsh/security/advisories/new)
for this repository. Include the release or commit, operating system,
expected behaviour and what you observed with a minimal sample. For
terminal issues, include the Zsh and terminal versions.

Keep sensitive details out of public issues. Remove credentials, private
paths, repository names and personal data from examples and logs. Revoke
any exposed credential. The current preview is the focus for fixes.

## What the application controls

Source Lyra only from a reviewed checkout in a dedicated Zsh process. It
runs with the caller's permissions. The caller supplies the check and action
functions, installer, executable paths and shell environment. Use a trusted
PATH and a private temporary directory. Keep code, function names and the
location of the optional doctor under application control.

Treat external labels as plain text. Use `lyra_text` or `fit` before adding
styles. Low-level frames can contain terminal controls. Do not pass them
unreviewed terminal output. Keep secrets out of labels, command arguments,
reports and diagnostic messages.

Review the plan first. Leave dry runs enabled when developing. An explicit
unattended installation authorizes the caller's actions without an
interactive prompt. Only the application can implement rollback for those
actions.

## What gets checked

Each push and pull request runs Zsh syntax and source checks, tests with
sample data and disposable terminals, and repeatable tests of text width,
report fields and selection rules. The security job scans Git history with
Gitleaks and checks workflows with Zizmor. These checks cover the library.
Applications using it still need to test their own callbacks and permissions.
