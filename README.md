Docker Composite Actions Documentation
======================================
This comprehensive guide covers the implementation of Akvo's composite actions, a collection of reusable GitHub Actions workflows designed to optimize the CI/CD pipeline. These composite actions offer standardized and tested solutions for essential development operations, including Docker container management, Kubernetes deployments, Node.js tasks, and remote server management via SSH. 

By following this guide, you can integrate these pre-built actions into your workflows, ensuring consistent and reliable deployment practices while minimizing boilerplate code and configuration errors. The composite actions are centrally maintained and version-controlled, enabling seamless updates and standardization across multiple projects.

Table of Contents
-----------------

*   [Docker Operations](#docker-operations)
*   [Kubernetes Operations](#kubernetes-operations)
*   [Node.js Operations](#nodejs-operations)
*   [SSH Operations](#ssh-operations)
*   [Pull Request Operations](#pull-request-operations)
*   [How to Implement Composite Actions](#how-to-implement-composite-actions)

Docker Operations
-----------------

### Docker Build Action

**Location**: `.github/actions/docker-build/action.yml`

Builds a Docker image with specified parameters.

#### Inputs:

*   `app-name`: Application name
*   `service-name`: Service name
*   `dockerfile-location`: Location of Dockerfile
*   `cluster-name`: Cluster name

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/docker-build
  with:
    app-name: 'my-app'
    service-name: 'backend'
    dockerfile-location: './src/Dockerfile'
    cluster-name: 'production'
```

### Docker Push Action

**Location**: `.github/actions/docker-push/action.yml`

Pushes a Docker image to Google Container Registry.

#### Inputs:

*   `app-name`: Application name
*   `service-name`: Service name
*   `gcloud-sa`: Google Cloud Service Account credentials
*   `cluster-name`: Cluster name

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/docker-push
  with:
    app-name: 'my-app'
    service-name: 'backend'
    gcloud-sa: ${{ secrets.GCLOUD_SERVICE_ACCOUNT }}
    cluster-name: 'production'
```

Kubernetes Operations
---------------------

### K8S Restart Action

**Location**: `.github/actions/k8s-restart/action.yml`

Restarts a Kubernetes deployment.

#### Inputs:

*   `deployment-name`: Name of the deployment to restart
*   `cluster-name`: Cluster name
*   `gcloud-sa`: Google Cloud Service Account credentials
*   `namespace-name`: Kubernetes namespace

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/k8s-restart
  with:
    deployment-name: 'my-deployment'
    cluster-name: 'production'
    gcloud-sa: ${{ secrets.GCLOUD_SERVICE_ACCOUNT }}
    namespace-name: 'default'
```

### K8S Rollout Action

**Location**: `.github/actions/k8s-rollout/action.yml`

Updates a Kubernetes deployment with a new image version.

#### Inputs:

*   `app-name`: Application name
*   `deployment-name`: Deployment name
*   `cluster-name`: Cluster name
*   `gcloud-sa`: Google Cloud Service Account credentials
*   `namespace-name`: Kubernetes namespace
*   `container-name`: Container name

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/k8s-rollout
  with:
    app-name: 'my-app'
    deployment-name: 'my-deployment'
    cluster-name: 'production'
    gcloud-sa: ${{ secrets.GCLOUD_SERVICE_ACCOUNT }}
    namespace-name: 'default'
    container-name: 'main-container'
```
Node.js Operations
------------------

### Node Operation Action

**Location**: `.github/actions/node-operation/action.yml`

Executes Node.js commands in a containerized environment.

#### Inputs:

*   `node-version`: Node.js version
*   `node-command`: Command to execute

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/node-operation
  with:
    node-version: '18'
    node-command: 'npm run test'
```

### NPM Operation Action

**Location**: `.github/actions/npm-operation/action.yml`

Executes NPM commands in a containerized environment.

#### Inputs:

*   `node-version`: Node.js version
*   `npm-command`: NPM command to execute

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/npm-operation
  with:
    node-version: '18'
    npm-command: 'install --production'
```

### Yarn Operation Action

**Location**: `.github/actions/yarn-operation/action.yml`

Runs Yarn install and build commands.

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/yarn-operation
```


SSH Operations
--------------

### SSH Command Action

**Location**: `.github/actions/ssh-command/action.yml`

Executes commands on a remote server via SSH.

#### Inputs:

*   `server-ip`: Server IP address
*   `server-ssh-port`: SSH port
*   `server-ssh-secret-key`: SSH private key
*   `server-ssh-user`: SSH username
*   `command`: Command to execute

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/ssh-command
  with:
    server-ip: '192.168.1.100'
    server-ssh-port: '22'
    server-ssh-secret-key: ${{ secrets.SSH_PRIVATE_KEY }}
    server-ssh-user: 'ubuntu'
    command: 'ls -la'
```

### Docker Compose Build and Restart Action

**Location**: `.github/actions/ssh-docker-compose/action.yml`

Pulls latest code and rebuilds/restarts Docker Compose services on a remote server.

#### Inputs:

*   `server-ip`: Server IP address
*   `server-ssh-port`: SSH port
*   `server-ssh-secret-key`: SSH private key
*   `server-ssh-user`: SSH username
*   `docker-compose-file`: Docker Compose file location

#### Usage Example:

```yaml
- uses: ./composite-actions/.github/actions/ssh-docker-compose
  with:
    server-ip: '192.168.1.100'
    server-ssh-port: '22'
    server-ssh-secret-key: ${{ secrets.SSH_PRIVATE_KEY }}
    server-ssh-user: 'ubuntu'
    docker-compose-file: './docker-compose.yml'
```


Pull Request Operations
-----------------------

### PR Size Action

**Location**: `.github/actions/pr-size/action.yml`

Labels a pull request `size/S`, `size/M` or `size/L` by lines added plus
deleted against its base, and can fail very large ones. It creates the labels
if missing. Unlike the actions above, it needs no checkout of this repository.
Pin it to the moving `v1` tag.

#### Inputs:

*   `small`: At most this many lines is `size/S` (default `200`)
*   `medium`: At most this many lines is `size/M`, more is `size/L` (default `400`)
*   `fail`: Fail when over this many lines, unless `approve-label` is on the PR; `0` never fails (default `0`)
*   `approve-label`: Label that lets a PR over `fail` pass (default `large-pr-approved`)
*   `exclude`: Newline-separated git pathspec globs not counted. The default
    skips lockfiles, migrations and snapshots; see `action.yml`. Setting it
    replaces the default, so repeat the default lines you still want.

#### Outputs:

*   `lines`: Lines counted
*   `size`: `S`, `M` or `L`

#### Usage Example:

```yaml
on:
  pull_request:
    # labeled/unlabeled re-check the fail limit when approve-label changes
    types: [opened, synchronize, reopened, labeled, unlabeled]

jobs:
  pr-size:
    runs-on: ubuntu-latest
    # an older run finishing last would put back a stale size label
    concurrency:
      group: pr-size-${{ github.event.pull_request.number }}
      cancel-in-progress: true
    permissions:
      contents: read
      pull-requests: write
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: akvo/composite-actions/.github/actions/pr-size@v1
        with:
          fail: '1000'
```

PRs from forks get a read-only token, so labelling fails there.

Run `.github/actions/pr-size/test.sh` to test the script locally.

### Quality Workflow

**Location**: `.github/workflows/quality.yml` (reusable, `on: workflow_call`)

Runs the same `make` targets developers run, per part, plus checks once per
pull request. Parts come from `.akvo/stack.yml` (`parts: [{path, lang,
framework}]`); only `python`, `javascript` and `typescript` parts are
checked, and the others are named in a notice. Each part needs `make check-<path>` and `make test-<path>`, running
its tools through `docker compose run`, so the runner needs only Docker and
make.

| Job | When | What |
|---|---|---|
| `check (<path>)` | always | `make check-<path>`; reviewdog posts findings on changed lines as PR review comments (`REVIEWDOG_REPORTER=github-pr-review`), or as a check on pushes |
| `test (<path>)` | always | `make test-<path>`; uploads `coverage.xml` (Python) or `coverage/lcov.info` as `coverage-<path>` |
| `pr` | PRs | PR Size, PR Template, Vale, Comment Blocks and Escape Hatches below |
| `diff-coverage` | PRs | Diff Coverage below, over the test reports |

#### Inputs:

*   `pr-size-small`, `pr-size-medium`, `pr-size-fail`, `pr-size-exclude`:
    passed to PR Size (same defaults)
*   `coverage-threshold`: Minimum percentage of changed lines covered, per part (default `80`)
*   `vale`: Lint the PR description and added prose with Vale (default `true`)
*   `actions-ref`: Ref of this repository the jobs take their actions from
    (default `v1`). A called workflow can't read its own `uses:` ref, so keep
    this equal to it; set it only to test a branch.

#### Usage Example:

```yaml
on:
  pull_request:
  push:
    branches: [main]

jobs:
  quality:
    uses: akvo/composite-actions/.github/workflows/quality.yml@v1
    permissions:
      contents: read
      pull-requests: write
      checks: write
    # with:
    #   pr-size-fail: '800'
```

The `permissions` block is required: a called workflow can't raise the
caller's token, so on repos whose default token is read-only, review
comments, checks and labels fail without it.

The PR checks read the description and labels live, so after editing the
description, re-run the failed job. PRs from forks get a read-only token:
review comments and labels fail there.

### PR Template Action

**Location**: `.github/actions/pr-template/action.yml`

Fails when the PR description lacks one of the sections `## Why`,
`## What changed`, `## How verified` and `## Risk / rollback`, or leaves one
empty: HTML comments, sub-headings and whitespace don't count, nor does a
bare `TODO`, `N/A` or `-`. It reads the description live, so re-running the
job after an edit checks the new text.

#### Usage Example:

```yaml
on:
  pull_request:
    types: [opened, edited, synchronize, reopened]

jobs:
  pr-template:
    runs-on: ubuntu-latest
    permissions:
      pull-requests: read
    steps:
      - uses: akvo/composite-actions/.github/actions/pr-template@v1
```

Run `.github/actions/pr-template/test.sh` to test the script locally.

### Escape Hatches Action

**Location**: `.github/actions/escape-hatches/action.yml`

Counts suppressions in the part paths where the branch left the base and at
HEAD, and fails when any pattern's count grew: lint, type and coverage
ignores such as `# noqa`, `eslint-disable` and `@ts-ignore` (the list is in
`escape-hatches.sh`). The table goes to the job summary.

#### Inputs:

*   `paths`: Part paths to count in, one per line (required)

#### Usage Example:

```yaml
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: akvo/composite-actions/.github/actions/escape-hatches@v1
        with:
          paths: |
            backend
            frontend
```

Run `.github/actions/escape-hatches/test.sh` to test the script locally.

### Diff Coverage Action

**Location**: `.github/actions/diff-coverage/action.yml`

Runs diff-cover per part over its coverage report and fails when the part's
changed lines are covered under `threshold`. Per part, since diff-cover can't
mix lcov and Cobertura in one run. Report paths relative to the part (and
Cobertura's container `/app` source) are pointed at the part folder first.

#### Inputs:

*   `reports`: Folder with one `coverage-<path>/` per part holding
    `coverage.xml` or `lcov.info` (required)
*   `threshold`: Minimum percentage (default `80`)

#### Usage Example:

```yaml
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: actions/download-artifact@v4
        with:
          pattern: coverage-*
          path: ${{ runner.temp }}/coverage
      - uses: akvo/composite-actions/.github/actions/diff-coverage@v1
        with:
          reports: ${{ runner.temp }}/coverage
```

Run `.github/actions/diff-coverage/test.sh` to test the script locally; it
needs diff-cover or uv.

### Vale Action

**Location**: `.github/actions/vale/action.yml`

Lints the PR description in full, and the lines a PR adds to Markdown files
and to comments and docstrings in Python, JS and TS, with Vale (pinned
Docker image) and the Akvo package in `vale/Akvo`:

*   `Akvo.AIWords` (error): words and phrases machine-written prose overuses,
    such as "delve", "robust" and "it's worth noting"
*   `Akvo.EmDash` (warning): more than one em dash in a paragraph
*   `Akvo.Wordy` (warning): long stand-ins for plain words, such as "in order
    to" for "to"
*   `Vale.Spelling` (error), with the Akvo word list
    (`vale/Akvo/styles/config/vocabularies/Akvo/accept.txt`) and the repo's
    own in `.vale/styles/config/vocabularies/Repo/accept.txt`
*   `Vale.Avoid` (error): team shorthand to spell out, listed in the Akvo
    `reject.txt`; empty for now, since Vale refuses a rule with no words

Errors fail; warnings only annotate. Findings appear as annotations on the
PR's changed lines. Like PR Template, it reads the description live.

For local runs, a repo's `.vale.ini` takes the same package from the latest
release:

```ini
StylesPath = .vale/styles
Packages = https://github.com/akvo/composite-actions/releases/latest/download/Akvo.zip
Vocab = Repo
```

Then `vale sync` (it also fetches the grammars Vale needs to read comments in
code) and `vale <files>`. Keep `.vale/styles/` out of git, except
`.vale/styles/config/vocabularies/Repo/`. CI reads only that word list, not
the rest of the repo's `.vale.ini`.

#### Usage Example:

```yaml
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: akvo/composite-actions/.github/actions/vale@v1
```

Run `.github/actions/vale/test.sh` to test the script locally; it needs
Docker and network.

### Comment Blocks Action

**Location**: `.github/actions/comment-blocks/action.yml`

Fails when a PR adds to a block of more than 3 consecutive comment lines:
`#` in Python, `//` in JS and TS. Docstrings, JSDoc (`/** */`) and a block
that opens the file (license, or after a shebang) don't count, nor do
comments after code on the same line. An existing long block passes until a
PR adds a line to it.

#### Usage Example:

```yaml
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: akvo/composite-actions/.github/actions/comment-blocks@v1
```

Run `.github/actions/comment-blocks/test.sh` to test the script locally.

### Release

Publishing a `v1.x` GitHub release runs `.github/workflows/release.yml`, which
attaches the Vale package as `Akvo.zip`.

Notes
-----

1.  All actions require appropriate permissions and credentials to be set up in your GitHub repository secrets.
2.  Google Cloud operations require a valid service account with appropriate permissions.
3.  SSH operations require valid SSH credentials and proper network access to the target servers.
4.  Docker operations assume Docker is installed and properly configured in the environment.

Error Handling
--------------

Most scripts include error handling with:

*   `set -e`: Exits on first error
*   `set -u`: Errors on undefined variables
*   `set -x`: Prints commands before execution (useful for debugging)

Security Considerations
-----------------------

1.  Always use secrets for sensitive information
2.  Use specific versions for base images
3.  Implement proper access controls
4.  Regularly update dependencies
5.  Follow the principle of least privilege

For more information about individual scripts and their specific implementations, refer to the script files in the `helpers/` directory.

How to Implement Composite Actions
==================================

Prerequisites
-------------

*   GitHub repository with your application code
*   GitHub Personal Access Token (PAT) with `repo` access
*   The PAT stored as `GH_PAT` in your repository secrets

Implementation Steps
--------------------

### 1\. Create Workflow File

Create a new workflow file (e.g., `.github/workflows/deploy.yml`) in your repository.

### 2\. Configure Checkouts

Add the following checkout configuration that includes two checkouts:

*   Main repository checkout to `src` directory
*   Composite actions checkout to `composite-actions` directory
```yaml
jobs:
  deploy:
    runs-on: ubuntu-latest
    environment: Test
    steps:
      - name: Checkout
        uses: actions/checkout@v4
        with:
          path: src
      - name: Checkout Akvo composite actions
        uses: actions/checkout@v4
        with:
          repository: akvo/composite-actions
          token: ${{ secrets.GH\_PAT }}
          path: composite-actions
          ref: 0.0.9
```
### 3\. Add Composite Actions

After the checkouts, you can use any of the available composite actions:

Example using Docker Build action
```yaml
- uses: ./composite-actions/.github/actions/docker-build
  with:
    app-name: 'your-app'
    service-name: 'your-service'
    dockerfile-location: './src/Dockerfile'
    cluster-name: 'your-cluster'
```
Available Actions
-----------------

You can use any of these actions after the checkouts:

*   `docker-build`
*   `docker-push`
*   `k8s-restart`
*   `k8s-rollout`
*   `node-operation`
*   `npm-operation`
*   `yarn-operation`
*   `ssh-command`
*   `ssh-docker-compose`
*   `rsync-to-server`

Important Notes
---------------

*   Ensure your PAT has necessary permissions
*   All paths in your workflow should reference the correct directory structure
*   Use appropriate environment variables and secrets

Impementation References
-----
1.  [Eswatini Droughtmap Hub](https://github.com/akvo/eswatini-droughtmap-hub/blob/main/.github/workflows/deploy.yml)
2.  [IDC Test](https://github.com/akvo/IDH-IDC/blob/main/.github/workflows/deploy.yml)
3.  [IDC Prod](https://github.com/akvo/IDH-IDC/blob/main/.github/workflows/release.yml)
4.  [Agriconnect (RagDoll)](https://github.com/akvo/rag-doll/blob/master/.github/workflows/deploy.yml)


