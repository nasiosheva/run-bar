# Runbar

Runbar is a native macOS menu bar app for monitoring selected command-line processes, local TCP listeners, and Docker containers.

## Requirements

- macOS 13 or later
- Swift 5.9 or later for building
- Docker CLI and a reachable daemon for optional container monitoring

## Build and run

```sh
swift test
bash scripts/package-app.sh
open dist/Runbar.app
```

The packaging script builds a release executable and creates `dist/Runbar.app`. Runbar appears in the menu bar rather than the Dock.

## Monitoring

Open Runbar from the menu bar and select the gear icon for Settings:

- Add recommended executables or provide a name and executable path manually. Command monitoring matches executable paths and may miss short-lived processes.
- Opt in to **Server lokal** to see TCP listeners with their process names, PIDs, and endpoints. This can include system services; processes that do not listen on TCP are not included.
- Opt in to **Docker** to list running containers using the active Docker context. A remote Docker context connects to its configured daemon.
- Add Colima from the recommendations to monitor its status and use its Start/Stop controls. Stopping Colima also stops its Docker runtime and running containers. Other targets may be monitored without Start/Stop controls.

Recommendations are suggestions, not an exhaustive inventory of CLI tools. Only selected command and service targets are monitored. Local server and Docker container discovery are disabled by default.

## Data and limitations

Selected targets are stored in `~/Library/Application Support/Runbar/monitored-targets.json`; discovery preferences are stored in macOS user defaults. Runbar does not collect terminal output or raw command arguments for command monitoring. Service checks and actions execute their configured CLI commands.

An undetected process is not necessarily stopped: permissions, polling intervals, and processes inside virtual machines or containers can affect visibility. Metro may appear as `node` on its listening port rather than by name.
