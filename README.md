# kindctl

Disposable [KIND](https://kind.sigs.k8s.io) clusters for application testing,
created and removed with a single command.

## Features

- **Cilium** v1.20.6 as the CNI.
- **Per-cluster image caches** for `docker.io`, `quay.io`, `ghcr.io` and
  `registry.k8s.io`, so nodes pull each image through a local registry. The
  caches are deleted together with the cluster.
- **[k8s-strip](https://github.com/saichler/k8s-strip)** removes CPU and memory
  requests and limits from app pods in all non-system namespaces.
- **Any topology**: choose the number of control-plane and worker nodes, and
  publish node ports on `localhost`.

## Requirements

- Linux on x86_64 or aarch64
- Docker, running and usable by your user
- `kind`, `kubectl`, `git`, `curl`, `tar` and `sha256sum`
- Internet access (GitHub and the image registries)

## Installation

```bash
curl -fsSL https://raw.githubusercontent.com/saichler/kindctl/main/install.sh | bash
```

Or from a clone:

```bash
git clone https://github.com/saichler/kindctl
cd kindctl
./install.sh
```

`kindctl` is installed to `~/.local/bin`. To choose another directory, set
`BINDIR` for the installer, for example `BINDIR=~/bin ./install.sh`. Run the
installer again to update.

## Usage

| Command | Description |
| --- | --- |
| `kindctl start <name> <control-planes> <workers> [--port P]...` | Create a cluster |
| `kindctl stop [name]` | Delete a cluster and its caches |
| `kindctl list` | List KIND clusters; `*` marks the current kubectl context |
| `kindctl set <name>` | Point kubectl at a cluster |
| `kindctl test [dir] [name]` | Run a project's end-to-end tests ([below](#end-to-end-tests)) |

A cluster name consists of lowercase letters, digits, `.` and `-`, and starts and
ends with a letter or digit. The name may be omitted from `stop` when `kindctl`
manages only one cluster.

### Examples

```bash
kindctl start dev 1 2               # 1 control plane, 2 workers
kindctl start web 1 2 --port 30080  # publish node port 30080
kindctl list
kindctl set dev
kindctl stop dev
```

`--port P` publishes port `P` of the nodes that run applications (the workers, or
the control planes when there are no workers): the first node on `localhost:P`,
the second on `localhost:P+1`, and so on. Repeat the option to publish more
ports, leaving enough room between them for one host port per node.

### k8s-strip UI

Forward the port, then read the password for the `admin` user:

```bash
kubectl --context kind-<name> -n k8s-strip port-forward service/k8s-strip-ui 9443:443
kubectl --context kind-<name> -n k8s-strip get secret k8s-strip-admin \
  -o jsonpath='{.data.password}' | base64 -d
```

## End-to-end tests

```bash
cd <project>/e2e
kindctl test              # all the tests
kindctl test TestName     # one test
```

With a test name, only the suites that have it are deployed and run. The cluster
and the images are made as for a full run.

Every run creates a new cluster (`e2e-<project>`), builds the images, runs every
suite on freshly deployed pods and removes the cluster. It shows the status of
each step and test, and ends with what failed. Subtests are part of their test:
their output is shown under it. The reports, logs and pod logs are
kept in `~/.cache/kindctl/test/<project>/`. It also needs `go` and `setsid`.

There is no configuration file; the layout of the directory says what to run:

| Path | Meaning |
| --- | --- |
| `*_test.go` | `//go:build e2e && <suite>` puts the tests in a suite |
| `pods/<name>/Dockerfile` | Built as `e2e/<name>:latest` and loaded into the cluster |
| `k8s/` | Manifests, deployed afresh before every suite |
| `cluster` | Optional: `<control-planes> <workers>`, default `1 3` |

The tests find the cluster's name in `E2E_CLUSTER`. Manifests use
`imagePullPolicy: Never` for the images built from `pods/`.

The build context of the Dockerfiles is the e2e directory. `COPY --from=<repo>`,
where `<repo>` is not a build stage, takes files from a repository: the project
itself, the directory next to it, or a clone from the same GitHub owner. Give an
image used this way a tag or a registry (`--from=alpine:3`), so it is not taken
for a repository.

Set `NOCACHE=1` to build the images without Docker's cache.

## How it works

On the first `start`, `kindctl` downloads a pinned Cilium CLI and builds the
latest `k8s-strip` image; both are kept for later runs, and `k8s-strip` is
rebuilt when its repository has a new commit. Downloads and build output are
stored in `~/.cache/kindctl`.

> **Warning:** these clusters are for testing only. etcd runs with
> `unsafe-no-fsync` for speed, so a host crash or power loss can corrupt a
> cluster. Recreate it if that happens.

## Uninstall

Stop your clusters first, then remove the script and its cache:

```bash
rm ~/.local/bin/kindctl
rm -rf ~/.cache/kindctl
```

## License

See [LICENSE](LICENSE).
