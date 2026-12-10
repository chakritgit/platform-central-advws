# Agent notes

- CLI tasks run as `php app/console.php <task> <action> [params]` (no colon syntax).
- Quick syntax verification: `php -l` on changed PHP files; there is no dedicated test suite for the Zitadel automation yet.
- On this Windows machine, PHP curl may need an explicit CA bundle for Zitadel Cloud, e.g. `php -d curl.cainfo='C:\Program Files\Git\mingw64\etc\ssl\certs\ca-bundle.crt' app/console.php zitadel probe`. Central DB checks additionally need the `pdo_mysql` extension enabled (`-d extension=pdo_mysql` locally) and a reachable database.
- Generated fixture SQL under `resource/ZitadelIntegration/fixtures/output/` is local evidence/working output and is intentionally git-ignored.
- Volt template verification: compile-check with `Phalcon\Mvc\View\Engine\Volt` bound to a `Phalcon\Mvc\View` whose viewsDir is `app/views/` (needed for `{% extends %}` resolution), then delete the generated `*.volt.php` artifacts next to the template. Parser quirk (Phalcon 5.23): nested `{% for %}` loops inside an `{% if %}...{% elseif %}` chain break compilation with "Unexpected ENDIF" — use separate sibling `{% if %}` blocks instead of `elseif` when the first branch contains nested loops.
- Lang keys live in `app/lang/en.php` + `app/lang/th.php` (kept key-identical) and are mirrored in `app/lang/_fragments/*.php` for the merge tooling; add new keys to all three.
- Phalcon's `string` request filter HTML-encodes quotes (`"` becomes `&quot;`). Do not use it for JSON or other raw textarea payloads; read those fields without a filter and escape them again only when rendering.
- DI registration is duplicated: `app/config/services.php` (web) and `app/console.php` (CLI) each hand-register services. Any new shared service must be added to BOTH or CLI tasks fail with "Service '…' is not registered in the container".
- Kubernetes/Trivy hardening verification: `trivy fs --scanners misconfig --severity CRITICAL,HIGH .` should report zero HIGH/CRITICAL misconfigurations. The hardened deployment uses read-only root filesystems; `ENV_MODE=development` password SSH remains for writable local containers but is incompatible with the hardened Kubernetes pod.
