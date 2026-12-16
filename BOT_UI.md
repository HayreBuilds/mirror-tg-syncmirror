# Interactive bot (@SyncMirrorBot)

`bot_ui.py` is the chat front-end. It reuses the same engine as `mirror.py`
(server-side copy, strict order, verification, rollback).

## One-time setup

1. In Telegram, open `@syncourse` -> **Add members** -> `@SyncMirrorBot`.
2. Make it **admin** with *Post messages* (recommended), or ensure members may post.
3. For private source channels, the mirroring **account** must be a member:
   the owner's `SESSION` account, or each allowed person's own account
   linked with `/link` (see below). Public sources need nothing.

## Run

```bash
cd /home/hayredin/Music/tg-syncmirror
./start.sh                # background
tail -f bot_ui.log        # watch
pkill -f bot_ui.py        # stop
```

Foreground instead:

```bash
./.venv/bin/python -u bot_ui.py
```

## Use it from Telegram

Open `https://t.me/SyncMirrorBot` -> **Start**, then:

1. first message link, e.g. `https://t.me/channel/100`
2. last message link, or `same` for only that message
3. destination: tap the default button (`@syncourse · topic 2`) or send another
   `@name`, t.me link, `-100…` id
4. topic id for forums (or `none`)
5. review card -> **Start now** (small ranges also auto-start)

The UI is card-based with inline buttons on every screen:

* **Home** — New mirror · Status · Recent jobs · Settings · Help
* **Review** — the range, payload size, protection/resume notes; Start · Target ·
  Topic · Cancel
* **Live job** — progress bar, delivered count, rate and ETA; Pause/Resume ·
  Stop · Open destination
* **Finished** — time, posts, rate, content check (matched/missing/duplicates);
  Continue after a stop · Verify · New mirror
* **Recent jobs** — last five runs, each with **Verify**
* **Settings** — auto-dedupe toggle, topic, destination

`/cancel` stops a running job (keeping delivered posts) or drops the current
step. `/menu`, `/status`, `/jobs`, `/settings` open the cards directly.

## Config (`.env`)

| key | meaning |
|---|---|
| `BOT_TOKEN` / `BOT_UI_TOKEN` | this bot's token |
| `ALLOWED_USERS` | comma-separated numeric ids allowed to use it (seed) |
| `OWNER_ID` | the owner who can add/remove allowed people |
| `DEFAULT_TARGET` | destination pre-filled by the button |
| `DEFAULT_TOPIC` | forum topic pre-filled (2 = Machine Learning) |
| `BOT_UI_SESSION` | session file name for the running bot |

Anyone not allowed is refused and shown their own id; the owner also gets a
one-tap **Allow** button in DM. The allowlist is managed inside the bot:

* `/allow` — access panel with Remove buttons and pending requests
* `/allow add 123456789` (or `@username`, or reply to a message with
  `/allow add`)
* `/allow remove 123456789`

Changes apply immediately and are saved in `allowlist.json` (gitignored), so
they survive restarts. The owner can never be removed. `ALLOWED_USERS` in
`.env` stays the seed list. Removing someone also drops and deletes their
linked session.

## Linking your own account (`/link`)

The owner keeps using the main `SESSION` account from `.env`. Every other
allowed person links their own Telegram account once so private channels and
groups **they** are a member of work:

1. send `/link` in the bot chat
2. scan the **QR code** in that message with your phone: Telegram → Settings
   → Devices → Link Desktop Device (or tap **✅ Approve login in Telegram**
   and approve the request instead). The QR refreshes automatically.
   On the computer you can also open the link shown in the message
   (`http://127.0.0.1:8767/link/<token>`) or `qr_link_<your id>.html` — they
   show the same QR and refresh it automatically.
3. if your account has two-step verification, enter the password:
   * **on the phone**: send it as the next chat message (exact text, spaces
     preserved) or `/password <pw>`; the message is deleted when possible
   * **on the PC**: use the masked password box on the local link page
     (`no autocorrect / no autocapitalize`, with a show-password toggle) —
     best if your phone keyboard auto-capitalizes the first letter

Telegram blocks login codes typed into a chat ("code was previously shared"),
so linking uses Telegram's own QR / one-tap approval flow instead of codes.
The QR image, page and link token are deleted/expired as soon as the login
ends.

After that, requests from your chat read, copy, verify and delete with your
linked account; the default destination is your own bot DM, and the owner's
session is never used for your request. `/unlink` removes the linked session.

* phone/code arguments and 2FA passwords are masked in `bot_ui.log` and
  deleted when Telegram allows
* sessions live in `user_sessions.json` (chmod 600, gitignored) and reconnect
  automatically after a restart
* an allowed user who has not linked an account is asked to `/link` instead
  of falling back to the owner's session

## Notes

* jobs run one at a time; a second request gets "a job is running"
* captions over 1024 chars are automatically continued as a reply
* Telegram copyright-blocked text stubs (`This message couldn't be displayed…`)
  are skipped and counted instead of being re-posted; they are excluded from
  verification because the media is not retrievable
* posts are paced (default 2 s between units); a Telegram rate-limit
  (`FloodWait`) shows **⏳ Telegram rate limit — waiting Ns** on the progress
  card, Stop interrupts the wait, and the delay backs off automatically
* a failing post is skipped and listed; posts that already succeeded are kept
* duplicated posts a job creates are removed automatically after a verified run
* history of runs: `bot_ui_history.jsonl`

## Optional destination

At the "Where should I post?" step you can send `skip` (or `default`, `-`) and
the bot uses `DEFAULT_TARGET` + `DEFAULT_TOPIC` from `.env`. The same values are
offered as buttons. Only when neither a button nor `skip` is used does it ask
for a chat/topic explicitly.

## Fast path (recommended)

Paste **one or two links in one message**:

```
https://t.me/SOURCE/100 https://t.me/SOURCE/120
```

The bot verifies the range, shows the preview, and uses the default destination
(`DEFAULT_TARGET` + `DEFAULT_TOPIC`) — no target question. One tap on **Start**.

* one link only  -> that single message
* add `@otherchat` (or a `-100…` id) anywhere in the same message to override
  the destination for that run
* **Change destination** button on the preview, if you prefer the step-by-step

## Commands

| command | purpose |
|---|---|
| `/start` or `/mirror` | begin the guided flow |
| `/status` | idle/busy, default target, current range |
| `/cancel` | drop the current setup |
| `/link` | QR / one-tap login to link your own account for private channels |
| `/unlink` | remove your linked account |
| `/help` | short instructions |

BotFather command list:

```
mirror - Mirror a range (paste start + end links)
status - Show state and defaults
cancel - Cancel the current setup
help - How to use the bot
```

## Default destination = this chat

`DEFAULT_TARGET=self` (the default in `.env`) makes the bot post the mirrored
messages **into the chat where you talk to it** (the bot DM). No group needed.

* add `@somechannel` in the same message to send that run elsewhere
* or tap **Change destination**
* `DEFAULT_TARGET=@syncourse` restores the group as default

## Private channels / groups (`t.me/c/...`)

A private chat has no username, so only an account that is already a member
can read it. The requester's mirroring account must be a member:

* **owner** — the `SESSION` account from `.env`
* **other allowed users** — link your own account with `/link` first

Then normal `t.me/c/<id>/<msg>` links work and are copied server-side with
that account. The owner's account cannot see private chats only you are in.

Invite links (`https://t.me/+HASH` or `...+/HASH/39 ...+/HASH/57`) still work
for the owner's session (or a linked user's account): it joins the chat, then
the range can be mirrored. If the account is refused
(`ChatInviteRequestAdminApproval` etc.), an admin must approve or add it.

## Owner account engine (`SESSION`)

The owner's `SESSION` reads/copies server-side (no downloads, no re-upload)
and still talks to you in the bot chat. Link the owner account once — either
way writes `SESSION=…` to `.env`:

**QR (no phone number needed)**
```bash
./.venv/bin/python -u qr_web.py
# open http://127.0.0.1:8765/qr.html on this computer
# phone: Settings → Devices → Link Desktop Device → scan
```

**Phone + code**
```bash
./.venv/bin/python login_user.py --phone +15551234567
./.venv/bin/python login_user.py --code 12345      # code Telegram sends you
./.venv/bin/python login_user.py --password '…'    # only if 2FA is on
```

The running bot watches `.env` and switches to the account engine within
~10 s — no restart. `/status` shows `🔑 engine: your account` when active.

Then private links work like any other:

```
https://t.me/c/3900018111/39 https://t.me/c/3900018111/57
```

Notes

* with the account engine, `DEFAULT_TARGET=self` posts into the bot chat via
  your account (server-side copy, instant); use `DEFAULT_TARGET=me` for Saved
  Messages, or `@group` / `-100…` for anywhere you can post
* remove the session with `./.venv/bin/python login_user.py --status` to check,
  or `sed -i 's/^SESSION=.*/SESSION=/' .env` + restart to go back to bot-only
* only one process may use a session file at a time; the daemon owns
  `bot_ui_syncmirror.session`, login helpers use their own files

## Running / stopping

```bash
./start.sh     # starts a supervisor that restarts the bot after crashes
./stop.sh      # stops supervisor + bot
tail -f bot_ui.log
```

The supervisor matters: when this machine loses connectivity for a while,
Telethon gives up after its retries; the supervisor relaunches it in 5 s.

## Linking the owner account (QR + 2FA)

```bash
./.venv/bin/python -u qr_web.py
```

Open `http://127.0.0.1:8765/` **on this computer**, scan with the phone. If the
account has two-step verification, the same page shows a password field — the
password is used locally and is never logged or sent to the bot. On success
`SESSION` goes into `.env` and the running bot switches within ~10 s.

Bare invite links now work too: send `https://t.me/+HASH` and the bot (or the
linked account) joins the chat; then normal `t.me/c/...` links resolve.

## Troubleshooting "no reply"

The bot logs every incoming update and pings Telegram every 45 s:

```bash
tail -f bot_ui.log
```

* `in 2078574296: '…' step=…` — the message reached the bot
* no `in` line at all — the update never arrived (network/connection)
* `[watchdog] ping failed` — connection is down; after 3 failures the process
  restarts itself, and the supervisor relaunches it if it exits
* still nothing? `./stop.sh && ./start.sh`

## Assistant

Two extra features ride on the same daemon (one Telegram connection):

* **DM drafts** — a private message to you produces a draft reply in the bot
  chat with Send / Edit / Rewrite / Dismiss. `dm_mode=auto` sends without asking.
  Off by default; `/ai on`.
* **Curated feed** — watches the sources you add, keeps the posts that match
  your preference profile, summarises them and posts them into the matching
  topic of your forum group. Deduped across sources, with a link to the
  original. `/feed on` after `/feed target @yourforum`.

Commands and environment knobs are listed in `COMMANDS.md`.
