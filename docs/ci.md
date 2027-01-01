# Continuous integration and releases

My Project uses GitHub Actions to check every change and to publish releases. Each automation is a **workflow**: a YAML file in [`.github/workflows/`](../.github/workflows). The rules for writing commits are in [`CONTRIBUTING.md`](../CONTRIBUTING.md).

These four workflows are the same in every Holobion project. The workflow that builds and tests the code depends on the language, so each project [adds its own](#add-the-workflow-of-your-language).

## At a glance

| File | Question it answers | Runs |
| ---- | ------------------- | ---- |
| [`pr-title.yml`](../.github/workflows/pr-title.yml) | Does the pull request title follow the commit convention? | Every pull request except the Release PR, when it is opened, updated or renamed |
| [`helm.yml`](../.github/workflows/helm.yml) | Is the Helm chart still valid? | Only when a file in `helm/` changes, except on the Release PR |
| [`docker.yml`](../.github/workflows/docker.yml) | How is the Docker image built and published? | On pull requests except the Release PR, on releases, or by hand |
| [`release.yml`](../.github/workflows/release.yml) | When and how do we cut a new version? | Each time a pull request is merged into `main` |

When you push again to a pull request, the `helm.yml` and `docker.yml` runs of the previous push are cancelled. Runs on `main` and release builds are never cancelled.

## One-time repository setup

A template copies files, not settings. Run both commands once, right after creating the repository.

Allow the release workflow to open the Release PR:

```bash
gh api --method PUT repos/Holobion/my-project/actions/permissions/workflow -f default_workflow_permissions=read -F can_approve_pull_request_reviews=true
```

Allow only squash merges, and use the pull request title as the commit message that release-please reads:

```bash
gh api --method PATCH repos/Holobion/my-project -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false -F delete_branch_on_merge=true -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY --silent
```

When the first command is refused, an organization owner must first enable **Allow GitHub Actions to create and approve pull requests** in the organization's **Settings, Actions, General**.

## Add the workflow of your language

Give the workflow that builds and tests your code the same two rules as the others, so that it only runs when it is useful. Replace `tests` with the name of your workflow:

```yaml
concurrency:
  group: tests-${{ github.event.pull_request.number || github.run_id }}
  cancel-in-progress: true

jobs:
  build:
    if: ${{ !startsWith(github.head_ref, 'release-please--') }}
```

- `concurrency` cancels the run of the previous push to the same pull request. Outside pull requests, each run has its own group, so none is cancelled.
- `if` skips the [Release PR](#checks-on-the-release-pr). Put it on every job that does not depend on another one.

## `pr-title.yml`: check the pull request title

**Why:** pull requests are squash-merged and the title becomes the commit message that release-please reads. A title that does not follow the [commit convention](../CONTRIBUTING.md#commit-convention) would silently be left out of the changelog.

**Job `validate`:** checks that the title has the form `type(scope): subject`, that the type is allowed, that the subject starts with a lowercase letter and that it does not end with a period. Breaking changes (`feat!: ...`) are accepted.

## `helm.yml`: check the chart

**Why:** a mistake in the chart only shows up when someone deploys it. This workflow finds it earlier.

**Job `lint`:**
1. downloads the PostgreSQL sub-chart the chart depends on;
2. runs `helm lint --strict`, which fails on any warning;
3. renders the chart four times: with the default values, with the optional security features, with the bundled PostgreSQL and with an external PostgreSQL server. Rendering fails if a template is broken, even in an option that is off by default.

## `docker.yml`: build and publish the image

**Why:** the Docker image is what actually runs, so it has to be built the same way every time.

**Job `build`:** builds the image from the `Dockerfile` and saves it to a file. It has no right to publish anything.

**Job `publish`:** pushes that exact file to the GitHub Container Registry. It is skipped on pull requests, and it is the only job allowed to write to the registry.

The workflow is never started by a push. It runs:

- on **pull requests** except the Release PR, to prove the image still builds, without publishing it;
- when **`release.yml`** calls it after a release;
- when you start it **by hand** from the Actions tab.

The image gets three tags: the version (`0.1.5`), `latest` when it is built from `main`, and `sha-<short>`. The version comes from `.release-please-manifest.json`, which exists in every project whatever its language.

## `release.yml`: cut a release

**Why:** nobody should edit version numbers or write changelogs by hand.

**Job `release-please`:** runs [release-please](https://github.com/googleapis/release-please), which keeps a **Release PR** open with the next version and the new `CHANGELOG.md` entry. When a maintainer merges it, release-please creates the tag (`v0.1.5`) and the GitHub Release.

**Job `docker`:** starts only if a release was just created. It calls `docker.yml` to build and publish the image of that release.

```
 feature branch ──► pull request ──► squash-merged into main
                                            │
                                            ▼
                         Release PR (opened, then kept up to date)
                                            │  a maintainer merges the Release PR
                                            ▼
              tag v0.1.5 + GitHub Release ──► image ghcr.io/holobion/my-project:0.1.5
```

Merging a documentation or chart pull request publishes nothing by itself.

Two files at the root configure release-please: `release-please-config.json` (how versions are computed) and `.release-please-manifest.json` (the last released version). The first release is `0.1.0`. While the project is below `1.0.0`, a breaking change raises the minor version and any other releasable change raises the patch version.

The release type in `release-please-config.json` says which language files hold the version. Except for `simple`, that file must exist before the first release: release-please fails on a `rust` project without a `Cargo.toml`.

### Checks on the Release PR

The Release PR only changes version numbers and the changelog, and the code it releases was already checked in its own pull request. The jobs of `pr-title.yml`, `helm.yml` and `docker.yml` therefore skip it: they ignore every branch whose name starts with `release-please--`.

The Release PR is opened and updated by a bot that uses the default `GITHUB_TOKEN`, so GitHub may still show an **Approve workflows to run** button. You can merge without clicking it, unless a check is required on `main`. In that case, approve the runs: their jobs are skipped, and GitHub counts a skipped job as passed.

## When something goes wrong

| Symptom | What to check |
| ------- | ------------- |
| No Release PR appears | No `feat`, `fix`, `perf` or `revert` was merged since the last release, a title does not follow the convention, or the repository setup above is missing. Read the logs of the `Release` run. |
| The tag exists but there is no image | The `docker` job failed. Fix the cause, then start `docker.yml` by hand. |
| The Release PR proposes the wrong version | Add a `Release-As: x.y.z` footer to a commit message. |
| `helm.yml` does not run on a pull request | The pull request does not change anything in `helm/`. This is expected. |
| The checks of the Release PR are skipped | This is expected, see [Checks on the Release PR](#checks-on-the-release-pr). |
| `PR title` fails | Rename the pull request. The check runs again by itself. |

To run a published image, see [`deployment.md`](deployment.md).
