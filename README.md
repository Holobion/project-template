# Project template

Starting point for every Holobion project. A project created from it has the same contribution rules, the same checks, the same release process and the same way to deploy, whatever its language.

It works from the first minute: it contains an example web page, packaged and deployable, that you replace with your application.

## What you get

| File | Role |
| ---- | ---- |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Workflow, commit convention and release process |
| [`pr-title.yml`](.github/workflows/pr-title.yml) | Checks that the pull request title follows the commit convention |
| [`docker.yml`](.github/workflows/docker.yml) | Builds the image, and publishes it on `ghcr.io` for a release |
| [`helm.yml`](.github/workflows/helm.yml) | Checks the Helm chart |
| [`release.yml`](.github/workflows/release.yml) | Computes the version, writes the changelog and cuts the release |
| [`helm/`](helm/README.md) | Chart with Ingress, optional PostgreSQL, NetworkPolicy and ServiceAccount |
| [`docs/ci.md`](docs/ci.md), [`docs/deployment.md`](docs/deployment.md) | How the automation and the deployment work |
| [`AGENTS.md`](AGENTS.md) | The same rules for AI assistants |

## Create a project

You need [Git](https://git-scm.com/), Perl (already present on Linux and macOS) and the [GitHub CLI](https://cli.github.com/), signed in. The commands use `MyApp` as an example.

1. Create the repository and clone it:

   ```bash
   gh repo create Holobion/MyApp --template Holobion/project-template --public --clone
   ```

   ```bash
   cd MyApp
   ```

2. Give the project its name and its release type:

   ```bash
   ./template/init.sh MyApp rust
   ```

   The name is the one of the repository: letters, digits and hyphens. Images, charts and Kubernetes resources use it in lowercase.

   | Release type | Where the version lives |
   | ------------ | ----------------------- |
   | `rust` | `Cargo.toml` and `Cargo.lock` |
   | `node` | `package.json` and its lock file |
   | `python` | `pyproject.toml` or `setup.py` |
   | `simple` | No language file, only the changelog and the chart |

   The script also removes what only serves the template, itself included.

3. Apply the GitHub settings, which a template does not copy. The commands are in [`docs/ci.md`](docs/ci.md#one-time-repository-setup).

4. Check that the example runs, then open `http://localhost:8080`:

   ```bash
   docker compose up --build
   ```

5. Replace the example with your application:
   - Write the `Dockerfile` of your project and delete `public/`. The container must serve HTTP on port `8080`.
   - Set the hosts of the Ingress, and PostgreSQL if you need it, in `helm/values.yaml`.
   - Add a workflow that builds and tests your code, with the two rules described in [`docs/ci.md`](docs/ci.md#add-the-workflow-of-your-language). [Krynon's `rust.yml`](https://github.com/Holobion/Krynon/blob/main/.github/workflows/rust.yml) is an example.
   - Complete the `README.md`.

Commit the initialisation on a branch and open a pull request, as for any other change. The first `feat` or `fix` merged into `main` prepares version `0.1.0`.

## Change the template

Existing projects keep their own copy of the files: a change made here only reaches the projects created afterwards.

The names `my-project` and `My Project` are placeholders that [`template/init.sh`](template/init.sh) replaces. The [`Template`](.github/workflows/template.yml) workflow initialises test projects and checks the result. To run the same test locally, with [Helm](https://helm.sh/docs/intro/install/) and `jq` installed:

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
```

```bash
./template/init.test.sh
```

The template itself has no release: `release.yml` skips template repositories.

## License

Mozilla Public License 2.0. See [`LICENSE`](LICENSE).
