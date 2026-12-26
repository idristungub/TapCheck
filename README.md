# TapCheck

[![Build and test](https://github.com/idristungub/TapCheck/actions/workflows/ci.yml/badge.svg)](https://github.com/idristungub/TapCheck/actions/workflows/ci.yml)

Helps people who look after buildings check that their water is at a safe temperature.

**The problem:** Legionella bacteria can grow in water that is neither hot nor cold, so care homes, schools and offices check their taps every month. On paper, a bad result can sit in a folder for weeks. When someone does repair it, nobody can be sure the water was checked again.

**What TapCheck does:**

- Shows which taps are due a check, for every building.
- Times how long to run the tap, and says straight away if the temperature is unsafe.
- Turns an unsafe result into a problem that stays open until it is repaired **and** a new check is safe.
- Takes readings from sensors, and shows them on open pages without reloading.

![A building's taps, with two that need repair](docs/images/building.jpg)

## Built with

Ruby on Rails 8, Hotwire (Turbo and Stimulus), Tailwind CSS, SQLite and Node.js.

There are two programs. The **app** is the website. The **gateway** is a small Node.js service that receives sensor messages, keeps them safe and passes them to the app.

## Run it

You need [Ruby 3.4](https://www.ruby-lang.org/en/downloads/) and [Node.js 22 or newer](https://nodejs.org/).

```
bundle install
ruby bin/rails db:prepare
ruby bin/rails tailwindcss:build
ruby bin/rails server
```

Open http://localhost:3000 and log in as `sam` with the password `demo-sam`. The buildings are invented.

To see a sensor reading arrive, open Meadow View Care Home and leave it on screen. Start the gateway in a second terminal:

```
cd gateway
npm start
```

Then send a pretend reading from a third:

```
cd gateway
npm run simulate -- SENSOR-11 43.5
```

## Test it

```
ruby bin/rails db:test:prepare test
ruby bin/rails test:system
cd gateway
npm test
```

`test:system` uses Chrome.

## Find your way around

| Folder | What is in it |
| --- | --- |
| `app/models` | The rules: what is safe, when a check is due, when a problem closes |
| `app/controllers` | What happens for each page or button |
| `app/views` | The pages |
| `app/javascript/controllers` | Two small Stimulus controllers: the timer and advice, and protecting half-typed forms |
| `gateway` | The Node.js service |
| `test` | Tests of the rules, API, pages and real browser |

More detail: [design decisions](docs/design.md) and [putting it on a server](docs/deployment.md).

## Limits

This is a portfolio project, not safety advice. It uses 50°C and above for hot water and below 20°C for cold. Some places need different limits, such as [health and care buildings](https://www.hse.gov.uk/legionnaires/hot-and-cold.htm), and it doesn't warn about water hot enough to scald.

Not included yet: different permissions for each person, email alerts, editing or removing taps, and reports to download.
