# Existing beta artifacts

These binaries predate the redesign. They are retained to keep existing Android download URLs working. The site builder checks the arm64 checksum before copying the package into its output. A new source commit does not update a signed APK.

Maintainers can run `scripts/build-release.ps1` with their signing configuration, verify both outputs on devices and update the checksum and download copy together. Never commit a signing key or replace a public release with a debug build.
