# Instructions for AI assistants

## Commits, pull requests and releases

The commit convention is defined in [`CONTRIBUTING.md`](CONTRIBUTING.md#commit-convention), which is the single source of truth. Read it before writing any commit message and follow it exactly.

Releases are generated from commit messages by release-please, so a wrong message produces a wrong version or changelog:

- Use Conventional Commits: `<type>(<optional scope>): <description>`, with the types listed in `CONTRIBUTING.md`.
- Write in English, in the imperative mood, in lowercase, without a trailing period, and keep the first line under 72 characters.
- Mark a breaking change with `!` after the type or scope and a `BREAKING CHANGE:` footer.
- Make one logical change per commit. Pull request titles follow the same format, because pull requests are squash-merged.
- Never edit the version of the project, the `appVersion` in `helm/Chart.yaml`, `.release-please-manifest.json` or `CHANGELOG.md`. The Release PR does it.
- Raise the chart `version` in `helm/Chart.yaml` by hand only when the chart itself changes.

## Deployment contract

The Docker image, the Compose file and the Helm chart rely on the same rules. Keep them true when you change the application:

- The container serves plain HTTP on port `8080`.
- `GET /` answers with a success status when the application is ready.
- The configuration comes from environment variables. PostgreSQL is described by `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_DB`.
- Secrets never appear in Git, in a values file or in the image.
