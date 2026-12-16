# Birdy

Birdy is the small microblog from *Opa: Up and Running*. Sign up, post
140-character messages, mention someone with `@name` or follow a `#topic`.
Profiles, posts and feeds are public. This is a teaching example.

## Run locally

Use [Opa](https://github.com/MLstate/opalang) 2.0.0-dev with typed SQLite support. Put `opa` and
[Bun](https://bun.sh/) on your path. In an opam shell, run

```sh
opa dev
```

Open <http://localhost:8080/> in a current browser. The default build needs
no JavaScript packages, SMTP relay or database service. Saving an Opa source
or asset triggers a rebuild, Bun hot reload and a refresh of connected pages.
A reload may sign you out. Keep `birdy.sqlite` and its journals outside
`resources/`. To build once and use a temporary database, run

```sh
opa build
bun --no-install app.js --db-file:birdy :memory:
```

Birdy creates the SQLite database on first use. Start with a fresh file
when switching from an older password policy.

## Action permissions

[`opa.policy.json`](opa.policy.json) makes the public feed read-only.
Only login may read a password hash. Login and activation can read
account status. The email column is hidden from typed reads. Follow lists
are public inputs to each user's feed. Registration may insert an account
once. Activation may set the status of an existing account after verification. Posting and following need
a signed-in session. Opa checks the username in the message key on
insert and permits changes only to the caller’s two follow lists.

Sign-in can issue a session after password verification. Passwords use
15 to 128 Unicode code points after NFC normalization. Both tiers check
the same rule. Opa gives the server an opaque `Crypto.Password.digest`
and stores the Argon2id encoding in SQLite. The login handler calls
`Crypto.Password.verify_optional` once for each well-formed submission,
including when the lookup returns no account.

Production registration requires `OPA_PASSWORD_BLOCKLIST`, the absolute
path to a private list of common and compromised passwords. Supply one
lowercase SHA-256 digest per line over the complete NFC-normalized UTF-8
entry. The service checks new enrollments locally. Mount a nonempty file
of at most 8 MiB and restart to update it. Set
`OPA_PASSWORD_BLOCKLIST_SHA256` to pin the file digest. Loopback
development can omit both settings. Plan account recovery before public
deployment.

## Run the server on WebAssembly

```sh
opa build --backend=wasm
bun --no-install app-wasm.js
```

Keep the generated `opa-<hash>.wasm` beside `app-wasm.js`. Use
`opa build --backend=wasm --bundle birdy.tar.gz` to package both files.
Birdy's controller, model and server-side view functions run in Wasm.
Bun hosts the runtime, SQLite and networking. The browser still runs
JavaScript. Both builds use the same schema and database location.

Use `opa dev --backend=wasm` for hot reload. To make Wasm the project
default, add `backend = wasm` above the first package in `opa.conf`.
The command-line flag `--backend=bun` selects the JavaScript build.

## Read the code

- [The model](src/model/) declares the schema, validates input and uses
  the signed-in identity for posts and follows. Messages store public
  usernames. Only the account row stores an email and a password hash.
- [The views](src/view/) use native forms and dialogs. The
  [composer](src/view/msg.opa) binds its textarea to local Opa `state`.
  The compiler updates the counter, preview and button in the browser.
  The server checks and parses the submitted message before writing it.
- [The controller](src/controller/main.opa) serves pages and local resources.
  [The stylesheet](resources/css/style.css) uses the original background tiles.
- The account context lives in the server process. Restarting the app
  signs everyone out. The database keeps the posts and accounts.

## Optional email activation

New accounts are active immediately in the default build. To require
confirmation, configure the sender domain and public URL in
[src/model/data.opa](src/model/data.opa). The example uses a local SMTP
relay on port 25. Only the registration action has a mail grant in
[opa.policy.json](opa.policy.json). The compiler drops that grant when
building without activation. Set the relay there and keep the default
Opa SMTP options. Install the optional transport in the application directory
and build a separate executable.

```sh
bun add nodemailer
bun run build:mail
bun --no-install app-mail.js
```

The confirmation button submits the code over the page's WebSocket.
The database stores its SHA-256 digest. Links expire after 24 hours and
stop working after confirmation. Use HTTPS outside local development.
A public deployment also needs mail delivery and recovery handling,
request limits and an account moderation policy.

## Verify the example

With sibling `opalang` and `play0` checkouts and a staged Opa installation,
run these from `opalang/`. The tests use disposable databases. The mail test
captures its own messages locally.

```sh
bun --no-install test/browser.ts _build/install/default birdy birdy-mail birdy-wasm birdy-mail-wasm
bun --no-install test/dev.ts _build/install/default
bun --no-install test/dev.ts _build/install/default --backend=wasm
```

To compare the two builds, start in `opalang/` with the same Opa compiler
on your path for both commands.

```sh
(cd ../birdy && opa build --backend=bun && opa build --backend=wasm)
bun --no-install tools/bench/birdy.ts --compare
```

The benchmark seeds a temporary SQLite database with 100,000 posts. It
alternates the two builds, verifies the returned posts and reports startup
time, total application size, latency on seven routes and throughput with
eight concurrent clients. Use `bun --no-install tools/bench/birdy.ts --help`
to adjust the workload.

## Authors and license

Adam Koprowski, Ida Swarczewskaja and Henri Binsztok wrote Birdy for the
Opa book. Contributions are welcome. See the [MIT license](LICENSE).
