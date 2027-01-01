# Aeri for FreeBSD

An unofficial FreeBSD 15 amd64 package of [Aeri](https://github.com/grapedjuice/aeri), built by GitHub Actions. Aeri's developers do not make or support it, so please do not report FreeBSD problems to them.

## Install

As root, with a package from the [releases](../../../releases):

```sh
pkg install ./aeri-0.5.2.pkg
```

FreeBSD 15.1 or newer is required. The package version is Aeri's own, followed by a revision such as `_2` only when the same version had to be rebuilt.

## How it is built

The [workflow](../.github/workflows/freebsd.yml) cross-compiles on Linux:

1. `version.sh` finds Aeri's newest stable tag. Nightlies are skipped.
2. `source.sh` downloads that source and three published libraries, checks their checksums and applies the port.
3. `sysroot.py` downloads FreeBSD's base system and libraries, checking checksums and FreeBSD's signature on its package list.
4. `cross-env.sh` sets up `clang` and `cargo` for FreeBSD.
5. `check-binary.py` makes sure every library and symbol the program needs exists on FreeBSD.
6. `make-pkg.sh` creates the package.

The source is taken from Aeri itself, so the copy of it in this repository does not need to be kept in sync.

| Trigger | Result |
|---|---|
| A change in `freebsd/`, or **Run workflow** in the Actions tab | A package under the run's artifacts, kept for 14 days, and a release if that package version has none |
| Every day | A build and a release when Aeri has a new stable version |

Releases are published only while `PUBLISH_RELEASES` in the workflow is `"true"`, and never twice for the same package version. With any other value, the daily check does nothing.

## When a build fails

| Message | Fix |
|---|---|
| The patch does not fit | Aeri changed the same lines: update `aeri-freebsd.patch` |
| Aeri no longer uses a library version | Update the file name and checksum in `crates.sha256`, and that library's part of the patch |
| `base.txz` cannot be downloaded | FreeBSD retired that release: update `RELEASE` and `BASE_SHA256` in `sysroot.py`, and the version in `cross-env.sh` |

New Linux-only code in Aeri can also need the FreeBSD condition. In a patched source folder, this lists the candidates:

```sh
git grep -n 'target_os = "linux"' src | grep -v freebsd
```

After a change for a version that already has a package, raise its number in `revisions`.

GitHub turns off a scheduled workflow after 60 days without repository activity. **Enable workflow** in the Actions tab turns it on again.

## What the port changes

| Area | Reason |
|---|---|
| Platform conditions | Tray (with its volume wheel), media controls, notifications, sign in, mini player and window code were enabled for Linux only |
| Sound | Plays through PipeWire or PulseAudio directly, with ALSA as the fallback |
| `egui-winit`, `eframe` | The application ID and focus signal were sent on Linux only; KDE needs the ID for the title bar icon |
| `pulseaudio` | Idle connections to the sound server were never closed |
| QuickJS bindings | None are published for FreeBSD, so they are generated during the build |
| Moving downloads | `renameat2` is replaced by Aeri's own hard link fallback |
| `yt-dlp`, NVIDIA detection, fonts | FreeBSD's paths and the Python version of `yt-dlp` |

Not available: Sing (vocal removal), automatic updates, Last.fm scrobbling, and the mini player's floating and pinning in Hyprland. Sign in has not been confirmed on FreeBSD.

## License

Aeri is licensed under [GPL-3.0](../LICENSE), and so is the port. The patched libraries are MIT, or MIT and Apache-2.0. Each release includes the exact source it was built from.
