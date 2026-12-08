# Agent notes

- CLI tasks run as `php app/console.php <task> <action> [params]` (no colon syntax).
- Quick syntax verification: `php -l` on changed PHP files; there is no dedicated test suite for the Zitadel automation yet.
- On this Windows machine, PHP curl may need an explicit CA bundle for Zitadel Cloud, e.g. `php -d curl.cainfo='C:\Program Files\Git\mingw64\etc\ssl\certs\ca-bundle.crt' app/console.php zitadel probe`. Central DB checks additionally need the `pdo_mysql` extension enabled (`-d extension=pdo_mysql` locally) and a reachable database.
- Generated fixture SQL under `resource/ZitadelIntegration/fixtures/output/` is local evidence/working output and is intentionally git-ignored.
