# Anastylosis

> *Anastylosis (n.):* reassembling a ruin from its own scattered pieces, using
> original material wherever it can be found.

You have the file. That's the fragment.

The title, the performers, the studio, the release date, the subtitles, the
knowledge that two files on your disk are the same scene: all of it existed
somewhere, and most of it is still out there.

These tools go and find those pieces, and rebuild the whole thing around the
file you already have.

**[anastylosis.org](https://anastylosis.org)** has a page for each tool, with downloads, and
[all the documentation](https://anastylosis.org/docs/).

## The tools

| Project | The piece it recovers |
|---|---|
| [**FSS**](https://github.com/Anastylosis/FSS) | **The metadata itself.** Every scene a studio has published: title, performers, date, description, scraped from the studio's own site, across 2000+ sites. |
| [**Custodian**](https://github.com/Anastylosis/Custodian) | **Identity.** Which files are the same scene, which scene is missing its metadata, and what to do about it, safely. |
| [**Apograph**](https://github.com/Anastylosis/Apograph) | **The clean copy.** Moves the performers and studios you want to keep from a catch-all library to a curated one: renamed, metadata carried across, every copy checked before the original is set aside. |
| [**MoanSubs**](https://github.com/Anastylosis/MoanSubs) | **Subtitles someone else already made.** A subtitle database keyed by video fingerprint, so a track reaches your copy even though your file is a different encode under a different name. Self-host the server, with its Stash plugin or Cove extension, or point them at the public node on [moansubs.org](https://moansubs.org). |
| [**MoanDrop**](https://github.com/Anastylosis/MoanDrop) | **The same subtitles, with no Stash in the picture.** Drop a video on the window, or use the CLI, and the subtitle lands next to the file as a sidecar that Plex, Jellyfin, Kodi and VLC all pick up unprompted. |
| [**Scriptorium**](https://github.com/Anastylosis/Scriptorium) | **Subtitles that don't exist yet.** faster-whisper transcribes, Ollama translates, both on your own hardware. Point it at a folder and leave it alone, or let it take requests from Stash or Cove tags. |
| [**Spolia**](https://github.com/Anastylosis/Spolia) | **The material.** Downloads whole albums and archives creator pages from many sites at once, with resume, or only the videos your Stash, Cove or folder does not have yet. Formerly MSD. |

## Start here

FSS is the one to try first: it is the piece everything else builds on, and it
works against a library you already have.

```sh
yay -S fss                          # Arch
sudo apt install ./fss_*_amd64.deb  # Debian, Ubuntu
sudo dnf install ./fss-*.x86_64.rpm # Fedora, RHEL
brew install anastylosis/tap/fss    # Homebrew, on Linux or macOS

fss scrape https://example.com/studio/some-studio
```

The `.deb` and `.rpm` are on the
[releases page](https://github.com/Anastylosis/FSS/releases/latest), alongside
a multi-arch Docker image and plain binaries for Linux, macOS and Windows. To get them
with `apt upgrade` or `dnf upgrade` instead, there is
[a repository you can add](https://packages.anastylosis.org).
Full instructions, including checksum and attestation verification, are in
[FSS's install guide](https://github.com/Anastylosis/FSS/blob/master/docs/install.md).

On **Windows**, with [Scoop](https://scoop.sh):

```powershell
scoop bucket add anastylosis https://github.com/Anastylosis/packages
scoop install anastylosis/fss
```

Windows is a supported platform: the full test suite runs on `windows-latest` in
CI, not just a cross-compile. To install by hand, there is a PowerShell walkthrough in
[FSS's install guide](https://github.com/Anastylosis/FSS/blob/master/docs/install.md#windows-powershell).

## Building on them

These libraries sit under the tools above and are useful on their own:

- [**stash-go**](https://github.com/Anastylosis/stash-go), a Go client for
  a running Stash server's GraphQL API.
- [**cove-go**](https://github.com/Anastylosis/cove-go), the same for a running
  Cove server's REST API.
- [**stashbox-go**](https://github.com/Anastylosis/stashbox-go), the same for a
  stash-box, such as StashDB: finding scenes, performers and studios, by
  fingerprint too.
- [**mediahash**](https://github.com/Anastylosis/mediahash), which computes
  Stash's `oshash` and perceptual video hash bit-for-bit, without importing the
  Stash module or running a Stash.
- [**subtitlematch**](https://github.com/Anastylosis/subtitlematch), which pairs
  loose subtitle files with the videos they belong to when the filenames only
  partly agree, using studio codes, title tokens and runtime.

FSS also exposes its scraper registry, scene model and matching engine as
[importable
packages](https://github.com/Anastylosis/FSS/blob/master/docs/library.md).

## What these are, and are not

Self-hosted, offline-capable, and built to run against libraries you own. They
read public pages and write to your disk, and nothing reports back on what your
library holds. MoanSubs is the one that talks to a server, and only halfway:
looking a subtitle up is anonymous and needs no account, the lookup sends
bucketed hash prefixes rather than your file's fingerprint, and only sharing a
subtitle back needs a free account on whichever node you use, which can be one
you run yourself.

[Stash](https://stashapp.cc) is the media manager these integrate with most
deeply, but a media manager is not a requirement: MoanDrop writes sidecars any
player reads, Scriptorium is happy watching a folder, and FSS will write JSON
or NFO and leave the filing to you.
Apograph, Custodian, FSS, MoanSubs, Scriptorium and Spolia also work with
[Cove](https://yourcove.net). The pieces these tools recover belong
to your library, not to whichever thing happens to be cataloguing it.

---

Shared CI/CD lives in [`.github`](https://github.com/Anastylosis/.github); the
Homebrew formulae in [`homebrew-tap`](https://github.com/Anastylosis/homebrew-tap); the apt and
rpm repositories and the Scoop manifests in [`packages`](https://github.com/Anastylosis/packages).
