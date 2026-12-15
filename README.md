# Birdy

Birdy is the small microblog from *Opa: Up and Running*. Sign up, post
140-character messages, mention someone with `@name` or follow a `#topic`.
Profiles, posts and feeds are public. This is a teaching example.

## Run locally

Use [the modern Opa toolchain](https://github.com/MLstate/opalang/tree/clean/rebirth)
with typed SQLite support and `Db.insert_if_absent`. Put `opa` and
[Bun](https://bun.sh/) on your path. In an opam shell, run

```sh
bun run build
bun start
```

Open <http://localhost:8080/> in a current browser. The default build needs
no JavaScript packages, SMTP relay or database service. Rebuild after editing
the Opa sources or embedded assets. Keep `birdy.sqlite` and its journals
outside `resources/`. To run with a temporary database, use

```sh
bun --no-install app.js --db-file:birdy :memory:
```

SQLite starts with an empty database. The application leaves historic
MongoDB data alone. An import would require a separate migration and a
password reset for old accounts. Sign-in accepts password hashes only.

## Read the code

- [The model](src/model/) declares the schema, validates input and uses
  the signed-in identity for posts and follows. Messages store public
  usernames. Only the account row stores an email and a password hash.
- [The views](src/view/) use native forms and dialogs. The browser previews
  a message locally. The server parses it again before writing it.
- [The controller](src/controller/main.opa) serves pages and local resources.
  [The stylesheet](resources/css/style.css) uses the original background tiles.
- The account context lives in the server process. Restarting the app
  signs everyone out. The database keeps the posts and accounts.

## Optional email activation

New accounts are active immediately in the default build. To require
confirmation, configure the sender domain and public URL in
[src/model/data.opa](src/model/data.opa). The example uses a local SMTP
relay on port 25. Install the optional transport in the application directory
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
bun --no-install test/browser.ts _build/install/default birdy birdy-mail
bun --no-install tools/bench/birdy.ts ../birdy/app.js 100000 35
```

## Authors and license

Adam Koprowski, Ida Swarczewskaja and Henri Binsztok wrote Birdy for the
Opa book. Contributions are welcome. See the [MIT license](LICENSE).
