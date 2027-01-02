# Anastylosis/.github

Reusable GitHub Actions workflows and org-wide defaults for the Anastylosis
projects, Go and Python alike.

Each project used to carry its own hand-maintained copy of the same pipeline.
They drifted — most visibly in action pins, where the same action sat at three
different versions across repos at once. These are the workflows themselves,
factored out so a change lands once.

## Workflows

| Workflow | Replaces | Notes |
|---|---|---|
| `tofu-ci.yml` | an OpenTofu/Terraform repo's `ci.yml` | `fmt -check` and `validate`; deliberately no `plan` |
| `tofu-apply.yml` | applying an OpenTofu config from a workstation | for the repo that owns the state: plan on every push and pull request, apply on manual dispatch |
| `python-ci.yml` | a Python repo's `ci.yml` | lint · test · informational pip-audit, plus opt-in offline isolation |
| `go-ci.yml` | a repo's `ci.yml` | test · lint · vulncheck · cross-build, plus opt-in platform, offline-isolation, fuzz, minimum-Go, API-compatibility, tidy and Homebrew formula checks; `vulncheck-fail` makes the vulnerability scan blocking; `test-shards` splits the test job across parallel runners |
| `go-release.yml` | a repo's `release.yml` | build · SHA256SUMS · attestation · changelog · GitHub release, plus opt-in nfpm, AUR, Homebrew and Scoop; every archive carries `LICENSE` and a generated `THIRD_PARTY_LICENSES.txt`; `ci-workflow` skips the test re-run when CI already passed on the tagged commit |
| `docker-publish.yml` | a repo's `docker.yml` **and** the docker job in its `release.yml` | one workflow, `mode: dev` or `mode: release` |
| `dependency-review.yml` | a repo's `dependency-review.yml` | opt-in; flags a PR introducing a known-vulnerable dependency |
| `server-release.yml` | noticing by chance that Cove, Stash or stash-box has a new release | weekly; runs a client library's live suites against the newest release and keeps one issue open with the outcome |
| `stash-integration.yml` | a manual "I tested it against my Stash" release gate | boots a throwaway Stash, seeds a fixture library, runs the caller's integration suite against it |

CodeQL is GitHub's default setup, enabled per repo in Settings → Code security;
there is deliberately no reusable workflow for it.

The rest check this repository itself: `self-check.yml` (actionlint, the caller
examples, the release notes), `go-selftest.yml`, `stash-integration-selftest.yml`
and the weekly `tool-pins.yml`.

Ready-to-copy caller files are in [`docs/callers/`](docs/callers/).

## Using these

```yaml
jobs:
  ci:
    uses: Anastylosis/.github/.github/workflows/go-ci.yml@v1
    permissions:
      contents: read
      checks: write
    secrets: inherit
    with:
      binary-name: my-tool
```

Three things that bite:

- **The path is doubled.** Reusable workflows must live in `.github/workflows/`
  of the repository that hosts them, and this repository is named `.github` —
  hence `Anastylosis/.github/.github/workflows/…`. Not a typo.
- **`secrets: inherit` is required** for anything using `AUR_SSH_PRIVATE_KEY`,
  `HOMEBREW_TAP_SSH_KEY` or `PACKAGES_SSH_KEY`. Reusable workflows receive no secrets by default.
  Codecov needs no secret at all — it authenticates with an OIDC token, which
  is why the CI callers grant `id-token: write`.
- **Permissions are capped by the caller, and a shortfall is fatal.** The
  `permissions:` block in the calling job is the ceiling; the reusable
  workflow cannot grant itself more. If it *requests* more, the run fails at
  startup — `startup_failure`, before a single step executes and with no log
  to read.

  In particular **every `go-ci.yml` caller must grant `id-token: write`**, even
  with `codecov: false`, because the test job declares it unconditionally for
  Codecov's OIDC auth. Copy the blocks from `docs/callers/` verbatim.

## Timeouts

Every job sets `timeout-minutes`, so a hang fails in minutes instead of holding
a runner for GitHub's default six hours. The limits are at least three times the
longest run seen across the org (December 2026); most jobs get 30 minutes. A
caller cannot override them, so raise the number here if a suite outgrows it.
Time spent waiting for a release approval does not count.

Inside a job, the main test run gives each package 20 minutes instead of Go's
10. A caller can set its own with `-timeout` in `test-flags`.

## Action pinning policy

Actions are pinned to **exact versions**, not moving major tags. A major tag
like `@v7` advances whenever `v7.x` ships, so an unrelated commit can turn CI
red — which is how one repo's linter silently moved from v1 to v2.

GitHub's own `actions/*` are pinned to a version tag; everything else to a
commit SHA with the version in a comment, because a third party's tag can be
moved. Dependabot updates both. It does not see tool versions held in input
defaults (golangci-lint, govulncheck, nfpm, OpenTofu, the Stash image) or
actionlint in `self-check.yml`. `tool-pins.yml` checks those every Monday and
keeps one issue listing the ones behind upstream; the bump itself is by hand.
`scripts/check-tool-pins.sh` prints the same list locally.

The reason to avoid exact pinning is normally that it means one Dependabot PR
per repo per bump. Centralising here makes it one PR total, so the policy costs
nothing.

## Versioning

Callers pin `@v1`, and `v1` is a pointer you move by hand. **`uses:` resolves
the literal ref** — a SHA, a tag, or a branch. There is no semver lookup, so
tagging `v1.2.0` and stopping there changes nothing for any caller, and the
edit looks like it simply had no effect. Moving `v1` is the act that ships it.

On every backward-compatible change, tag the release and move the pointer:

```sh
git tag -a v1.2.0 -m "<what changed>" && git push origin v1.2.0
git tag -f v1 v1.2.0^{} && git push --force origin v1
```

The immutable `v1.x.y` tag is what you pin to if a `v1` ever breaks a repo, and
the only way to answer "what did `v1` mean last month". It is optional; `v1`
alone works.

The `release-tags` ruleset protects `refs/tags/v*.*.*` against deletion and
update, so `v1.2.0` cannot be rewritten. It deliberately does **not** match
`refs/tags/v*`, or it would also freeze `v1` — the one tag that has to move.
Widening that pattern will break releases.

Breaking an input means `v2` and a per-repo migration, so prefer adding an
input with a default that preserves current behaviour.

`@v1` moving is a deliberate exception to the pinning policy above: this
repository is ours, and pinning callers to a SHA would mean a PR per repo per
change — the exact problem this repository exists to remove.

## Testing a change here

`go-selftest.yml` runs `go-ci.yml` and `go-release.yml` from the current commit
against the programs in `selftest/`: one plain, one cgo. It also collects
Spolia's licences, as the two have no dependencies. The releases use
`dry-run: true`, which builds and packages but publishes nothing. **Move `v1`
only once it is green.** The root `go.mod` and `nfpm.yaml` exist for it alone;
the reusable workflows expect both at a repository's root.

`selftest/release-notes.sh` checks the text of the release page. Given a
checkout and a tag, it prints what that release would say.

Neither covers the publish steps (signing, attestation, AUR, tap push). `docker-publish.yml` and `python-ci.yml` have no self-test either.

## The text of a release

`go-release.yml` puts together the release page:

1. **What changed**: the tag's section of `CHANGELOG.md`
   (`## v1.2.3 (2026-01-02) — a few words`), or without one the message of an
   annotated tag (`v1.2.3: a few words`, then the text). Those few words open
   the text in bold; the title is only the tag. A line such as `Fixed:`
   becomes a heading, wrapped lines are joined, as GitHub would show each
   break, and files of the repository are linked at the tag. `Co-authored-by:`
   lines at the end of the message stay in the tag.
2. **Install**: the `install-instructions` input, `{{version}}` being the
   version without its `v`.
3. Folded away: the commits, and how to verify a download and the image.

With neither a section nor a message, the commits are the text.

## New releases of a server

cove-go, stash-go and stashbox-go are each tested against one release of a
server that others publish. `server-release.yml` runs weekly in each. When the
server has a newer release, it starts the library's rig with it, runs the live
suites, and opens an issue that says what failed and what changed in the API.
It closes the issue once the library's `Tested…Version` has caught up; closed by
hand, the issue stays closed for that release.

What a repository needs for it is at the top of the workflow. To try one release
without touching the issues, run the workflow by hand with a version.

GitHub switches scheduled workflows off in a public repository after 60 days
without activity. The Actions tab turns them on again.

## Licences in what a release ships

`go-release.yml` puts two files into every archive: the repo's `LICENSE`, and
`THIRD_PARTY_LICENSES.txt` with the licences of Go, of every module in the
binary and of embedded files that have one beside them. A module without a
licence file stops the release. `actions/licenses` makes both files. What
each repo adds itself:
- **`nfpm.yaml`** packages `dist/LICENSE` and `dist/THIRD_PARTY_LICENSES.txt`.
- **A `Dockerfile`** copies them; `docker-publish.yml` generates the second for
  Go images, and the brackets let a local build pass without it:
  `COPY LICENSE THIRD_PARTY_LICENSES.tx[t] /usr/share/doc/<name>/`
- **Bundles a repo packs itself** use `Anastylosis/.github/actions/licenses@v1`.

## Publishing to the Homebrew tap

`go-release.yml` renders the caller's `packaging/homebrew/<formula>.rb`
template into [`homebrew-tap`](https://github.com/Anastylosis/homebrew-tap),
substituting the version and the per-platform checksums it reads back out of
that release's own `SHA256SUMS` — so a formula cannot claim a hash the release
does not have. Set `homebrew: true` and `homebrew-tap: Anastylosis/homebrew-tap`.

This job and the AUR one run in the caller's `publish` environment. Keep both
keys as secrets of that environment and limit it to `v*` tags: as repository or
org secrets, any workflow on any branch can read them.

The credential is `HOMEBREW_TAP_SSH_KEY`, a **write deploy key** on the tap. A deploy key rather than a token because it never
expires (nothing to rotate) and reaches exactly one repository; `GITHUB_TOKEN`
cannot write to another repo at all. Deploy keys are enabled org-wide, which
they are not by default.

One tap holds every project's formula, so two repos releasing at once both
clone, commit and push, and the slower one is rejected as non-fast-forward.
The job rebases and retries — the commits touch different `Formula/*.rb` files,
so there is nothing to conflict over.

The formula is audited twice before it lands: `check-homebrew-formula: true` in
`go-ci.yml` audits the template on every push, and the release job repeats the
audit online, which also checks that the archive URL works. If that second audit fails, the
GitHub release is already out but the tap keeps its previous version; fix the
template and tag a patch release.

The tap has its own CI that runs `brew audit --online`, `brew install` and
`brew test` on every formula, plus a weekly cron: formulae point at release
assets, so a deleted or retagged release breaks installs without anything in
either repository changing.

## Publishing to the Scoop bucket

Scoop is a package manager for Windows. With `scoop: true`, `go-release.yml` renders
`packaging/scoop/<name>.json` into `bucket/` of
[`packages`](https://github.com/Anastylosis/packages). The credential is `PACKAGES_SSH_KEY`, a
write deploy key on that repository. The template has two placeholders, `__VERSION__` and
`__SHA256_WINDOWS_AMD64__`.

Before the push, the job downloads the release's Windows archive and checks that the
address, the checksum and the program name in the manifest match it. The CI of `packages` then
installs every manifest on Windows, also once a week.

The same push makes `packages` publish the release's `.deb` and `.rpm` files to our apt and rpm
repositories. A new program also needs a line in its `apps.txt`.

## Stash integration

`stash-integration.yml` starts `stashapp/stash` in a container, generates a
four-clip library with the ffmpeg inside that image (the runner image no
longer ships one), scans and phashes it, creates a performer and a
studio, then runs the caller's test command with the endpoint in the
environment. The caller needs `contents: read` and nothing else — no OIDC
token, no secrets.

| Input | Default | What it is for |
|---|---|---|
| `url-env-var` | *(required)* | Variable the tests read the URL from. Custodian uses `SFX_INT_STASH_URL`, stash-go uses `STASH_URL` |
| `seeded-env-var` | `''` | Exported as `1`. The switch that lets tests **assert** the fixtures exist instead of skipping on an empty library |
| `api-key-env-var` | `''` | Exported **empty** — Stash runs unauthenticated here (see below) |
| `test-command` | `go test -tags=integration -count=1 ./...` | Run under `bash -o pipefail -c` |
| `go-version-file` | `go.mod` | Empty skips `setup-go`, for a non-Go test command |
| `stash-image` | `stashapp/stash:v0.32.1` | Pinned |
| `stash-port` | `9999` | Published straight through to the container |
| `library-writable` | `false` | Mounts the fixture library read-write, for tests that move or delete files |

What the fixtures give the tests: **three scenes**, one of them a single scene
holding **two files** with the same oshash; **one duplicate group** at phash
distance 0 (an mp4 and its stream-copy mkv remux); **one performer and one
studio**. Scan plus phash takes about five seconds.

Two things worth knowing before adopting it:

- **`seeded-env-var` is what makes the job able to fail.** A suite that skips
  when it finds nothing passes just as happily against an empty Stash, and
  that is the state most integration tests are written in. Gate the
  assertions on this variable and keep the old skip when `url-env-var` is
  unset, so a plain `go test ./...` stays hermetic.
- **Stash boots headless via a GraphQL mutation, not env vars.** Contrary to
  what the `STASH_*` variables suggest, v0.31.1 comes up in `SETUP` state with
  an empty library and panics on `findScenes`; `scripts/stash-seed.sh` calls
  `setup(input: {...})` to write the config and migrate. The same reason there
  is no API key: `generateAPIKey` returns `""` until a username is configured,
  and configuring one locks the instance to 401 before the key can be read.

## What deliberately stays per-repo

- **`scripts/go-version.sh`.** Still useful locally
  (`docker build --build-arg GO_VERSION=$(scripts/go-version.sh) .`), but the
  workflows read `go.mod` inline, so no repo needs a copy for CI to work.
- **Release install instructions.** Genuinely per-project; passed in via the
  `install-instructions` input. The checksum and attestation verification
  sections that follow it were identical everywhere and are generated here.

## License

MIT, see [LICENSE](LICENSE), so the workflows and templates can be copied freely.
Versions up to v1.19.0 were GPL-3.0-only.
