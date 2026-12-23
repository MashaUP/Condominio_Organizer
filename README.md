# CondominioOrganizer

**A notice board, a calendar and a shared folder for an apartment building. Residents join with a code, the building manager runs everything else.**

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)
![Ruby 4.0](https://img.shields.io/badge/Ruby-4.0-CC342D?logo=ruby&logoColor=white)
![Rails 8.1](https://img.shields.io/badge/Rails-8.1-D30001?logo=rubyonrails&logoColor=white)
![SQLite](https://img.shields.io/badge/SQLite-3-003B57?logo=sqlite&logoColor=white)

![The page of a building: façade with one lit window per resident, notice board, calendar](docs/img/bacheca.png)

Every building has its own page. The façade at the top has one lit window for each person who has joined; below it are the notices, the comments and the coming events. The interface is in Italian.

## Who does what

| | Can do |
|:--|:--|
| **Anyone** | Sign up with a password or with Google, write to the staff |
| **Signed-in user** | Join with an invitation code, look for a building by city or by distance and ask to join, or open a new one |
| **Resident** | Write notices and comments, see the events, use their own Drive folder |
| **Building manager** | Invite, accept and remove residents, moderate the board, plan meetings and payments, e-mail everyone, appoint other managers |
| **Site staff** | Moderate every building, see the figures of the site, write to the managers |

A building never stays without a manager: if the last one leaves, the role goes to whoever joined first.

## How it fits together

```mermaid
flowchart LR
    B([Browser]) --> R[Rails, one process]
    R --> D[(SQLite and uploaded files)]
    R -->|address to coordinates| N([OpenStreetMap Nominatim])
    R -.->|optional| S([Your mailbox, SMTP])
    R -.->|optional, manager's account| G([Google: Gmail, Calendar, Drive])
```

One container and one volume. No Node.js, no separate database, no job queue. Google and e-mail are optional: without them the site works and says what is switched off. More in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Run it

You need [Docker](https://docs.docker.com/get-docker/) with Compose.

```bash
cp .env.example .env
openssl rand -hex 64        # paste the result after SECRET_KEY_BASE=
docker compose up --build -d
```

Open <http://localhost:3000>, sign up and create the first building. To join the site staff, sign up and then run:

```bash
docker compose exec sito ruby bin/rails staff:nomina EMAIL=your@address
```

`docker compose down` stops the site and keeps the data; add `-v` to delete the data too. The site answers only on this computer: before opening it to others, read [SECURITY.md](SECURITY.md).

## E-mail and Google

Fill in the lines you need in `.env`, then run `docker compose up -d` again. The file is in `.gitignore` and must never be published.

**E-mail** sends invitations, events, messages and password resets. Set `EMAIL_DI_SERVIZIO` and `PASSWORD_EMAIL_SENDER`. With Gmail the password must be an [app password](https://myaccount.google.com/apppasswords).

**Google** adds sign-in with Google. A manager who links their account also sends e-mail from their own Gmail, puts events on their Google Calendar with the residents as guests, and shares a Drive folder with a private subfolder for each resident.

1. In the [Google Cloud console](https://console.cloud.google.com/apis/library) enable *Gmail API*, *Google Calendar API* and *Google Drive API*.
2. In [Credentials](https://console.cloud.google.com/apis/credentials) create an *OAuth client ID* of type *Web application* with this redirect address, copied exactly:
   `http://localhost:3000/users/auth/google_oauth2/callback`
3. Copy the two values into `GOOGLE_API_ID` and `GOOGLE_API_SECRET`.
4. While the Google app is in *Testing*, add each address as a test user.

The site asks only for permission to send e-mail, manage calendar events and handle the files it creates. It cannot read your mail or the rest of your Drive.

## If something goes wrong

| What you see | What to do |
|:--|:--|
| `manca nel file .env` when starting | `SECRET_KEY_BASE` is empty: create it with the command above |
| "Questo indirizzo non è quello del sito" | You opened an address different from `APP_URL` |
| `redirect_uri_mismatch` from Google | The address registered in the console is not identical to the one above |
| Google asks to be linked again every week | Normal while the Google app is in *Testing*: the permission expires after seven days |
| "Google non ha dato tutti i permessi" | In *Account* press *Ricollega Google* and accept every item |
| "L'invio di email è spento" | The mailbox is not set in `.env` |
| Searching by distance finds nothing | The address was not located. Buildings can always be found by city |

*Stato e aggiornamenti*, at the bottom of every page, checks for a new version and prepares a report without personal data.

## Develop

You need Ruby 4.0 and [libvips](https://www.libvips.org/install.html). On Windows, use WSL.

```bash
bundle install
ruby bin/rails db:prepare      # creates the database and a sample building
ruby bin/rails server
```

Sign in as `interno1@example.com` (manager) or `staff@example.com`, password `condominio`. E-mails end up in `tmp/mails`.

```bash
ruby bin/controlla             # versions, documents, secrets, syntax
ruby bin/brakeman --no-pager   # security scan
ruby bin/rails test            # models, permissions, pages, Google stand-in
ruby bin/rails test:system     # a real browser, needs Chrome
```

What the tests cover, and what they do not, is in [docs/TEST_PLAN.md](docs/TEST_PLAN.md).

| Path | Content |
|:--|:--|
| `app/models/ability.rb` | Every permission, in one file |
| `app/services/` | Google and e-mail |
| `app/controllers/`, `app/views/` | Pages |
| `lib/progetto.rb` | Version, links, update check |
| `test/` | Tests and the Google stand-in |

## About

Born in 2022 as a group project for a university course on software applications and computer security. Version 2 keeps the idea, the roles and the vocabulary, and rewrites the code: the [changelog](CHANGELOG.md) says what changed and why.
