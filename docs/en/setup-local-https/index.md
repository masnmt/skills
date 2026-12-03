# HTTPS skill

**A skill for people who want to open their local development environment over HTTPS, without warnings.**

It issues a certificate with mkcert on the host and generates, in your repository, an environment where Caddy in Docker terminates TLS.

This documentation calls setup-local-https the "**HTTPS skill**".

## Common problems

- **You run on `http://localhost:8080` and later get caught by the differences from HTTPS in production.** Cookie `Secure`, the URLs the app builds, and "not opened over HTTPS" warnings cannot be checked locally
- **You click through a self-signed certificate warning every time.** Each time you rebuild the environment, you import a certificate authority into the browser again
- **On WSL2, only the Windows browser does not trust the certificate.** Running `mkcert -install` inside WSL does not help, because the browser runs on the Windows side
- **You want to imitate a rental server's PHP locally, but cannot check whether `.htaccess` takes effect.** Imitate it with nginx and `.htaccess` is not read
- **After putting a web server in front, PHP sees the same client address for everyone.** Anything that counts by IP address (such as the limit on failed logins) locks everyone out after one person fails

## What you get

**A warning-free HTTPS environment you open by a name such as `https://<name>.localhost/`.**

```sh
cd docker/rental-server
bash issue-certs.sh          # issue the certificate with mkcert (certs/ is not tracked by git)
docker compose up -d --build
```

- **It asks for your requirements first and picks the smallest setup that meets them.** Caddy alone for static files, Caddy + Apache + PHP-FPM for PHP that needs `.htaccess`, and so on, from five setups ([Choosing a setup](./backends))
- **mkcert on the host issues the certificate.** There is one certificate authority per machine; once it is trusted, rebuilding the environment needs no re-import. The authority's private key is never passed to a container
- **On WSL2, it guides you through making the Windows browser trust the authority.** Operations that change the machine's trust store are shown as steps for you to run
- **Ports are published only on 127.0.0.1.** Development environments often have no authentication, and anything reachable from the LAN can be operated by others
- **PHP behaves like a rental server.** It starts from `php.ini-production`, runs as the owner of the files, and receives the real client address even behind the front server

## What to read next

- [Usage](./usage) — installation, how to call it, what it asks, what it places
- [Choosing a setup](./backends) — the five setups, and what each can and cannot check
- [Installation](/en/guide/install)
