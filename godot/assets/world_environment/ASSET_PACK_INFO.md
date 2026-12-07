# External environment asset pack

The Android build downloads the pinned upstream repository below and copies its
environment content into this folder before Godot import/export.

- Source: https://github.com/petroulacl/fps-buildings-env-kit
- Pinned source commit: `1dd8e932402deb82422920df2e7fd079391e55d3`
- License stated by upstream: CC0 / Public Domain
- Upstream contents: modular buildings, road props, vegetation GLBs, 2K HDRIs,
  and PBR ground texture maps.
- Original asset credits are listed in `SOURCE_README.md` in the build workspace.

These are environment/level-building resources, not replacements for the
original detailed tank, aircraft, or ship models. They must be selectively
placed in battlefield scenes and optimized with LODs before final release.
