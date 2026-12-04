# Usage

A skill that makes your local development environment open over HTTPS.
It issues a certificate with mkcert on the host and generates, in your repository, the smallest setup that meets your requirements, with Caddy in Docker terminating TLS.

```
Browser ──HTTPS──> Caddy (terminates TLS; certificate issued by mkcert on the host) ──HTTP──> backend (only when needed)
```

Its reports and the files it generates (the README and the comments in the configuration) are in Japanese.

## Installation

The steps to install all five skills at once are in [Installation](/en/guide/install). To install only this skill:

```sh
npx skills add masnmt/skills --skill setup-local-https -g
```

Install it with `-g`, into your home. It generates an environment in other repositories; installed into a project, the skill itself would become a tracked file of the repository it generates into.

It needs Docker (Compose v2) and mkcert ([Requirements](/en/guide/requirements)).

## How to call it

Call `/setup-local-https` in the repository you want to open over HTTPS. **It runs only when called.**
Arguments become instructions for that run (what to serve, host name, location, and so on).

## What it asks

It first asks for your requirements, and the answers decide the setup ([Choosing a setup](./backends)).

1. What to serve — static files, PHP, or another app's server (such as a Node.js development server)
2. For PHP, whether `.htaccess` is needed
3. For PHP without `.htaccess`, whether to imitate the web server's (nginx's) behavior too

Then it decides the name, location, host name, and port. Each has a default, and they are shown together in a confirmation.

| Item | Default |
|---|---|
| Location | `docker/<environment name>/` |
| Host names | `<repository name>.localhost` and `localhost` |
| HTTPS port | 443. If another environment uses it, it suggests a free number (such as 8443) |
| PHP version | Matches the target server or the app's requirements |
| User that runs PHP | The owner of the files (the same as most shared rental servers) |
| Upload size limit | 16MB, aligned between PHP and what passes requests to it (Caddy, nginx) |

**`*.localhost` opens without editing `/etc/hosts`.** Browsers and curl send `*.localhost` to this machine without a DNS lookup.
It mainly uses a name other than plain `localhost` because some apps treat `localhost` specially (for example, not showing the "not opened over HTTPS" warning on `localhost`).

## Preparing the machine

**The browser must trust mkcert's certificate authority.** This is once per machine.
The skill only reads whether it is done, and if something is missing, shows the steps and stops. **It does not run operations that change the machine's trust store for you.**

| Environment | What to do |
|---|---|
| Linux | Install mkcert (on Debian and Ubuntu, `sudo apt install mkcert libnss3-tools`) and run `mkcert -install` |
| macOS | Run `mkcert -install` after `brew install mkcert` (plus `brew install nss` if you use Firefox). The authority goes into the system keychain, and you are asked for an administrator password |
| WSL2 | After doing the same as Linux inside WSL, also import the authority into the Windows certificate store, because the browser runs on the Windows side |

On WSL2, the import is run in Windows PowerShell. Get the path by running `wslpath -m "$(mkcert -CAROOT)/rootCA.pem"` inside WSL.

```powershell
Import-Certificate -CertStoreLocation Cert:\CurrentUser\Root -FilePath <path printed by wslpath>
```

## What it places

| Item | Contents |
|---|---|
| Environment folder (default `docker/<environment name>/`) | `compose.yml`, the Caddy configuration, the backend's configuration (if any), `issue-certs.sh`, `README.md` |
| `certs/` (inside the environment folder) | The certificate and key issued by mkcert. **Not tracked by git** (hidden by the `.gitignore` inside) |

**The generated files belong to the repository.** Change them to fit the repository as you like.
Updating the skill does not change environments already generated. Called again in the same repository, it looks at the existing environment and asks whether to fix it or create one under another name.

The generated `README.md` covers usage (issuing the certificate, starting, stopping) and what the setup matches and does not match in production.
Notes specific to the app (such as the app treating `localhost` specially) are added too.

## Starting and checking

After generating, the skill starts the environment and checks that it opens with the certificate verified against mkcert's authority (it does not skip verification with `curl -k`).
For PHP setups, it checks one behavior of the app (such as Cookie `Secure`) to see that the app judges the request to be HTTPS.

**You check in the browser that no warning appears.** Even when curl passes, the browser warns if the authority is not in its trust store.

## More

- [Choosing a setup](./backends)
- [Requirements](/en/guide/requirements)
