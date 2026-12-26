# Design decisions

## How the parts fit together

```mermaid
flowchart LR
    Sensors[Sensor company] -->|signed message| Gateway[Gateway, Node.js]
    Gateway -->|up to 100 readings| App[App, Rails]
    Phone[Engineer's phone] -->|check| App
    App -->|live update| Office[Open pages]
    App --> DB[(SQLite)]
    App -->|find the area| Postcodes[postcodes.io]
```

## Tables

```mermaid
erDiagram
    Site ||--o{ Outlet : has
    Outlet ||--o{ Reading : has
    Outlet ||--o{ Problem : has
    Reading ||--o| Problem : "can open"
    User ||--o{ Reading : records
    User ||--o{ Problem : repairs
```

An outlet is a tap or shower. It keeps a copy of its newest temperature and time, so a list of buildings doesn't need to search every reading. The copy is only changed in one place, `Outlet#record!`, in the same transaction as the reading.

## The life of a problem

```mermaid
stateDiagram-v2
    [*] --> NeedsRepair: unsafe reading
    NeedsRepair --> NeedsCheck: repair recorded
    NeedsCheck --> Closed: safe reading
    NeedsCheck --> NeedsRepair: unsafe reading
    Closed --> [*]
```

A safe reading *before* any repair doesn't close it, because temperatures go up and down. The database allows only one open problem for each outlet.

## Hotwire, not a separate JavaScript app

Rails sends finished HTML, and Turbo puts it in the page. There is one place for the rules and one app to run, and very little JavaScript.

| Need | Used |
| --- | --- |
| Save a check without moving the page | Turbo Stream that replaces one row and the totals |
| Open past checks inside a row | Turbo Frame |
| Show other people's changes | Turbo page refresh, sent over a WebSocket |
| Countdown and instant advice | Stimulus |

A refresh tells the browser that something changed. The browser asks for the page again and changes only what is different, so a private page's content is never sent to the wrong person.

**A problem this caused:** a refresh could wipe a temperature while someone was typing it. `draft_controller.js` tells Turbo to leave that form alone. A browser test covers it.

## Why the gateway is separate

- Sensor companies each have their own message format. The gateway turns theirs into ours, so the app only knows one.
- It keeps each reading in a file until the app has it. If the app is being updated, nothing is lost.

A reading can be sent twice, for example if the network fails just after the app saves it. Each has an id that must be unique, so the second one is ignored.

Sensors that lose their connection can send old readings late. These are kept, but don't replace newer ones.

## Security

- Sensor messages are signed (HMAC-SHA256) with a shared secret, and the gateway uses a token to talk to the app.
- Passwords are stored as bcrypt hashes, and login attempts are limited.
- A content security policy only allows scripts from this site.

## SQLite

One file, with no database server to look after. It suits one server and this amount of writing. To run several servers, change to PostgreSQL, and change `config/cable.yml` so that live updates reach all of them.
