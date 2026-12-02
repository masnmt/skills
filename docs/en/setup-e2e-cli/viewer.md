# Shared viewer and ui --vnc

## Shared viewer

The `report` and `ui` screens are not exposed directly on host ports.
Instead, a Caddy instance (the viewer), **one per repository**, gathers them on a single host port and **routes them by host name**.

```
http://<E2E_ID>.e2e.localhost:<port>/       latest HTML report (report)
http://<E2E_ID>.ui.e2e.localhost:<port>/    UI mode (ui)
http://<E2E_ID>.vnc.e2e.localhost:<port>/   noVNC (ui --vnc)
```

- **You don't have to remember ports.** It starts at 9323 and moves up to 9324, 9325 if taken. The port it got is shown by `status` and in the startup banner
- **No `/etc/hosts` or DNS needed.** Both curl and Chromium resolve `*.localhost` to loopback. Browsers treat `*.localhost` as a secure context, so there is no warning even without TLS
- You can open the `report` of several `e2e-cli.sh` in the same repository at the same time. Same port, only the host names differ
- The URL printed when `run` finishes still returns 502 at that point. The destination comes up only once you start `report`

### Published on loopback only

The viewer is published **only on the host's 127.0.0.1** (since assets 1.5.3).
The viewer chooses the destination by host name alone and has no authentication. If it were reachable from the LAN, anyone there could operate UI mode and read traces (request contents, cookies).
`*.localhost` resolves to loopback, so closing it off does not change how you open it.

- **You can open it from a Windows browser even on WSL.** In WSL's NAT mode, ports that the Docker Engine inside WSL publishes on 127.0.0.1 are reachable from Windows at `localhost` and `*.e2e.localhost`
- A viewer started with assets 1.5.2 or earlier stays published the old way (reachable from the LAN) until it is taken down. `run` / `ui` / `report` print a warning; if nobody is using it, take it down with `clean --viewer`

### Taking it down

The viewer does not go down when `run` / `ui` / `report` finish, because another `E2E_ID` in the same repository may be using it.
`clean` also leaves it in place by default (even `clean --all` does). When you no longer need it, remove it with `clean --viewer`.

Even after the assets are replaced, a running viewer keeps its old configuration. While the configuration is outdated, a warning appears at every startup.

## ui --vnc

When you start with `ui --vnc`, tests run from UI mode run in a headed browser, and you can watch that screen through noVNC.

- A panel showing the same screen also floats inside the UI mode screen. To view it larger in another tab, open `<E2E_ID>.vnc.e2e.localhost`
- **It is view-only.** The VNC server listens only on loopback inside the container, and only the viewing path is exposed to the outside
- Whether it is headed is decided at startup and cannot be switched midway
- Giving `--vnc` to anything other than `ui` stops with exit code 2
