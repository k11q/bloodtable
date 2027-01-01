# Security

## Report a problem

Please do not open an issue for it. [Report it privately on GitHub](https://github.com/k11q/bloodtable/security/advisories/new) instead: only you and the
maintainer can read that.

Say which version you have, what you did, and what somebody could do with it. Leave out real passwords, addresses and data.

Examples are a password in a log or file, a statement that runs without the question that Safe Mode asks for, something sent to a server that did not prove who it
is, or an update that the app installs although the signature does not fit.

## Versions

Only the newest release gets fixes. **Check for Updates…** in the app's menu installs it.

## What is known

- The cryptography and TLS of Blood have not been audited, and the app uses them. Do not use it for servers that matter yet.
- The app is not signed with a certificate from Apple. Updates inside the app have a signature of their own, which the app checks. The install line, Homebrew and
  a download from the releases trust GitHub.
- Some servers cannot refuse changes by themselves, so there only the app keeps a connection read-only. The [README](README.md) names them.
