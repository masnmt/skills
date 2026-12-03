# Choosing a setup

**Pick the smallest setup that meets the requirements.** The fewer containers, the fewer differences from production to explain, and the fewer places to break.
In every setup, Caddy in front terminates TLS.

| Requirement | Setup | Containers |
|---|---|---|
| Static files only (including serving that imitates a CDN) | `static` | Caddy |
| Another app's server (such as a Node.js development server) | `proxy` | Caddy |
| PHP. No `.htaccess`, and no need to imitate the web server | `php-caddy` | Caddy + PHP-FPM |
| PHP. No `.htaccess`, but imitate an nginx server, or a server where a front proxy terminates TLS | `php-nginx` | Caddy + nginx + PHP-FPM |
| PHP. `.htaccess` is needed | `php-apache` | Caddy + Apache + PHP-FPM |

If none fits, the skill says so instead of generating.

## static

Caddy serves static files, compressed (`zstd`, `gzip`). The served folder is mounted read-only, so a rebuild shows up without restarting.

- Add CDN cache headers (`Cache-Control`) or serving under a path other than the site root (such as GitHub Pages' `/<repository name>/`) as the comments in the Caddy configuration describe
- Cannot check: behavior specific to the CDN (caching at the edge, invalidation time, headers it adds)

## proxy

Puts Caddy in front of an app's server running on the host. Start the app's server separately.

- Requests go to the app over HTTP with `X-Forwarded-Proto: https`. WebSocket (such as a development server's HMR) passes through as is
- **Caddy runs on the host network.** The app's server is reached even when it listens on 127.0.0.1, so it is not exposed to the LAN. Caddy, too, listens only on 127.0.0.1
- If the app's server checks `Host`, it needs a setting that allows the host name. Vite allows `*.localhost` by default
- **Not checked on Docker Desktop (macOS and others).** Host networking in Docker Desktop is a feature of 4.34 and later that you turn on in the settings (Resources → Network, "Enable host networking"). If it still does not open, the skill says so

## php-caddy

Caddy passes `.php` straight to PHP-FPM. The smallest PHP setup.

- PHP receives `$_SERVER['HTTPS']` as `on`, and `X-Forwarded-Proto: https` too (close to a server where the web server itself terminates TLS)
- Missing files return 404 (like a rental server). To send missing paths to `index.php` as frameworks do, delete the `try_files` line in the Caddy configuration
- Anything starting with `.` (`.env`, temporary files written midway, and so on) is not served
- Cannot check: behavior specific to web servers (nginx, Apache) and `.htaccess`. The behavior of a server where a front proxy terminates TLS (no `HTTPS`; told only by `X-Forwarded-Proto`)

## php-nginx

nginx serves the site and passes `.php` to PHP-FPM. Caddy in front terminates TLS.

- PHP is not given `HTTPS` and tells HTTPS by `X-Forwarded-Proto` (the same as a server where a proxy terminates TLS)
- The client IP address is restored from the `X-Forwarded-For` that Caddy adds. Without that, PHP sees Caddy as the client for everyone
- nginx's upload size (`client_max_body_size`) is aligned with PHP. With nginx's default of 1m, requests over 1MB get 413
- A direct port without TLS (such as `http://localhost:8080/`) can be published too, to see the behavior when opened over HTTP
- Cannot check: Apache and `.htaccess`

## php-apache

Apache reads `.htaccess`, serves the site, and passes `.php` to PHP-FPM. Caddy in front terminates TLS.
This also imitates rental servers that have Apache behind a front nginx (Caddy plays the front nginx).

- The real Apache reads `.htaccess`, so you can check directly whether protections written in `.htaccess` take effect
- Only names starting with `.ht` (`.htaccess`, `.htpasswd`) are not served. Other names starting with `.` are served (Apache's default as is)
- The client IP address and how HTTPS is told are the same as `php-nginx`
- PHP runs on PHP-FPM, so `php_value` and `php_flag` in `.htaccess` have no effect. Change PHP settings with `.user.ini`
- Cannot check: behavior specific to the front server. On servers where the front nginx serves static files itself, `.htaccess` does not apply to those files

## Common to the PHP setups

- **Starts from `php.ini-production`.** The official images have no `php.ini` and otherwise run with PHP's defaults (errors shown on screen, and so on)
- **PHP runs as the owner of the files.** The same as most shared rental servers; files PHP writes can be deleted by the user on the host as is. To see write permissions with a different user, change `LOCAL_UID` and `LOCAL_GID` and start again
- **`open_basedir` is not set.** Some rental servers set it; uncomment the line in the PHP configuration to try it
- **Cannot check:** differences in PHP settings per server (disabled functions, extensions, limits) and the real certificate. Even if it works here, check once on the real server
