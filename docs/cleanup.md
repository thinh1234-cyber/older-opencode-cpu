# Clean up after a build

Before deleting anything, locate the current launcher with `type -a opencode`
and inspect the target path in `~/.local/bin/opencode`. Keep the directory
that contains the target executable, one rollback launcher, and the active
OpenCode config, data and provider credentials.

| Files | When to clean up |
| --- | --- |
| Downloaded artifact ZIP and tarball | After extracting them and verifying the binaries with `sha256sum --check --strict SHA256SUMS`. Keep one archive if you need offline reinstall after the Actions artifact expires. |
| Bun, WebKit and OpenCode source trees, toolchains and build caches | Once the corresponding build is no longer running and any fixes worth keeping are in Git. Keep the full work directory if you still need to resume that build. |
| Test profiles, PTY logs, and core dumps | After finishing diagnosis. Logs and dumps can contain local data, so keep them out of public commits and attachments. |
| Older OpenCode install directories | After verifying the selected launcher and checking that there are no other launchers or scripts pointing to the older binary. Keep anything still needed for rollback. |

For a new install, use a stable path such as
`~/.local/share/opencode-ssse3/2.1.2`. Run the launcher installer from the
verified artifact before retiring any former artifact directory.
