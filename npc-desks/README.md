# npc-desks

Isolated desktops for coding agents. Each employee, an [opencode](https://github.com/anomalyco/opencode) agent, gets one container with a [Sanguine](https://github.com/vasilvestre/sanguine) desktop of its own. You give it a mission in a text file, you watch it work in Work OS or in your browser, and you get a folder with its report.

**Alpha.** Read [Walls](#walls) and [Limits](#limits) before you trust it with anything.

## You need

- Linux on x86_64. Two of the programs in the image are downloaded for that only. Nothing else has been tried.
- Docker Engine 28 or later: the `isolated` network mode came with it.
- About 3 GB of disk for the image, and 350 MB of memory per desk, more while it works.

## Use it

From this folder:

```sh
./desk.sh start 2                       # builds, starts desks 1 and 2, prints their links
./desk.sh mission 1 examples/hello.md   # gives desk 1 a mission
./desk.sh reports 1 hello               # copies what it made to reports/hello
./desk.sh news                          # who is done, stuck or needs you
./desk.sh list                          # the desks that are open
./desk.sh link 1                        # the link to desk 1 again
./desk.sh log 1                         # every host it contacted, or tried to
./desk.sh stop 1                        # erases desk 1
```

Write in the journal of a desk to talk to its employee, even when its mission is over. With no mission yet, your message starts one.

The numbers at the bottom of the desk are its workspaces: 1 holds the journal and opencode, 2 the file the employee shows you (the earlier ones wait in the bar), 3 the other terminals it opens for you. A new mission closes the opencode of the last one and sends its files to the `Agents` workspace, unless that mission still runs.

`NPC_LANGUAGE=French ./desk.sh start` makes new desks whose employees write to you in French. English is the default.

`NPC_PROJECT=~/code/shop ./desk.sh one 2` says which project desk 2 works for. Work OS then seats its employee in that project's office. It is only a name: the desk still cannot see the folder.

## Missions and reports

This is the whole interface, for you or for any tool that hands out work:

- **In:** a text file. `fix-login.md` is the mission `fix-login`; the name must be new on that desk. The employee also gets [rules.md](rules.md), so your file only says what to do.
- **Out:** the files at the top of `/desk/fix-login`, copied to `reports/fix-login` by `./desk.sh reports 1 fix-login`. The employee writes `report.md` last.
- **Along the way:** `./desk.sh events` prints what happened on every open desk, `./desk.sh events 1` on one.

One JSON object per line, oldest first for each desk:

```json
{"v":1,"desk":"npc1","time":"2026-12-27T10:14:29.120Z","mission":"fix-login","event":"report_ready","note":""}
```

| `event` | Means |
|---|---|
| `received` | the mission is on the desk |
| `started` | the employee began, or began again after a message from you |
| `needs_you` | it stopped without a report. The note is the last thing it said in its journal, most often its question: answer there |
| `report_ready` | it stopped, and `report.md` is there |
| `failed` | the model or opencode gave up; `note` says why |

`v` changes when a field changes meaning or goes away; ignore the fields and events you do not know. The lines are kept on the desk, in `/desk/.events.jsonl`, and go when it is erased. The employee could write there too, so `report_ready` is a claim and not a proof. There is no server and no webhook: a tool runs the command when it wants to know. Adapters for other tools belong in those tools.

`./desk.sh news` says the same for people: one `- ` line for each mission that is done, stuck or waiting. Work OS brings those lines as they are, if you put the full path of that command in `~/.config/work-os/bulletin`. It looks every 10 minutes.

A mission can only use what the desk can reach: GitHub, npm, ready-made Nix packages and the model. [examples/opencode-issue.md](examples/opencode-issue.md) is a bigger one, which reproduces an opencode issue:

```sh
sed 's/{{ISSUE}}/76117/g' examples/opencode-issue.md > issue-76117.md
./desk.sh mission 2 issue-76117.md
```

Two more commands serve such tools. `./desk.sh mission 1 fix-login.md some-folder` also puts the files at the top of that folder in `/desk/fix-login/attached`. `./desk.sh rerun 2 reports/fix-login` runs the `check.sh` of a report on another desk, without its employee; the last line is `exit` and its code.

## The supervisor

`supervisor.mjs` hands out topics, checks the work and only brings you what matters. It needs Node 24 or later on this machine.

### Talk to it

You need no command: the supervisor has a desk in Work OS, in the office named NPC. Write to it as to any agent. It starts at once, shows who does what, asks you there when it needs you, and answers in the same discussion. What you write meanwhile waits its turn. Three words are orders when they are alone in a message:

- `stop` stops everyone, `go` carries on where they were. `go` also takes up what a restart of the PC, Docker or the daily limit cut.
- `skip` gives up the request that asks you a question.

It cannot open the files you attach. To set it up, once, from this folder:

```sh
mkdir -p ~/.config/work-os && echo "NPC_LANGUAGE=English $PWD/supervisor.mjs" > ~/.config/work-os/supervisor
```

Your own agent can hand it work too, with the skill in [`skills/npc-supervisor`](skills/npc-supervisor/SKILL.md): link that folder into `~/.agents/skills` for opencode, or `~/.claude/skills` for Claude Code. Then "give this to the supervisor" is enough.

### Commands

```sh
./supervisor.mjs say "Compare these two packages, then write the script with the better one"   # as a message in Work OS
./supervisor.mjs ask "Compare these two packages, then write the script with the better one"
./supervisor.mjs run fix-login.md faq.md   # topics you split yourself, one file each
./supervisor.mjs resume ask-1227134906     # takes up a request again after a stop, a restart, the daily limit or your answer
./supervisor.mjs status                    # every desk, every topic
./supervisor.mjs news                      # results, and who needs you
./supervisor.mjs stop                      # stops its employees, keeps their desks to look at
```

### How it works

`ask` and `say` take a whole request:

1. An employee, the lead, splits it into 1 to 6 topics, and says which ones need the result of another. Its desk reaches the model and nothing else, so its plan comes from your words and not from a web page.
2. The topics go out, several at once where they can. A topic gets the files of those it needs, and is not started if one of them did not hold.
3. Each one is checked as below.
4. A last employee writes one answer for you from the results, in `reports/<request>-1-answer/report.md`. Nobody checks that text: the reports it names are beside it in `reports/`.

For each topic:

1. An employee, the tester, writes `accept.sh` from the topic, before anyone does the work. The supervisor runs it once on an empty folder: a test that passes there is thrown away.
2. Another employee, the author, does the work. They see the test, but the supervisor runs its own copy of it on a new desk. If it fails, the topic goes back with what it printed.
3. A third employee, the checker, on another new desk and with a Go key on another model than the author, tries to prove the work wrong.
4. Refuted, the topic goes back with the objection. After 3 rounds it stops and tells you.

An author who finds the test wrong can contest it. If the checker agrees with them, you decide: a failing test never ends in "it holds". Without a test, the author writes a `check.sh` instead, and the result says so.

| Result | Means |
|---|---|
| checked, it holds | the test written beforehand passes on a new desk, and the checker confirmed |
| only the author wrote a test | the same, with the author's own `check.sh` |
| the test written beforehand fails | the author contests the test and the checker agrees: look at `contest.md` |
| waits for your answer | the author cannot go on without you |
| a colleague agrees, but no script proves it | the checker confirmed, without any script |
| could not be checked | the checker could not tell, or failed |
| did not hold | every round was refuted or failed |
| not started | a topic it needed did not hold |

**Only the plan comes from a model.** The rest of the supervisor is a program with fixed rules. The plan is checked field by field, and can only name topics for contained desks. From any other employee it takes one word out of three, an exit code and the checked events; the rest goes to the next desk as files. A trapped employee can still lie in its files, and the next one can believe it: "it holds" is a strong hint, so read before you publish. What you ask does go into the missions as it is, so do not paste a stranger's text in it.

It sees every desk but only erases those it made itself. Settings, with their defaults: `NPC_POOL="6 7 8"` (desk numbers it may take), `NPC_ROUNDS=3`, `NPC_MISSIONS_PER_DAY=30` (days in UTC), `NPC_MINUTES=45` for one mission, `NPC_CHECKER_MODEL`. By day, an employee who asks you something keeps its desk until you answer in its journal. It writes what it did in `supervisor/log.jsonl`. That log is the checkpoint: `resume` goes through a request again and skips each step that ended. An employee who was cut leaves its files and a short `notes.md`, which the next one starts from. Only requests can be resumed. For a topic from `run`, rename its file and run it.

### At night

```sh
./supervisor.mjs add "Reproduce the three oldest open issues of ..."   # into the queue, for later
./supervisor.mjs night 06:30                                           # works through it until 06:30
```

`night` first takes up what an earlier night left, then the queue, oldest first, one request at a time. At the stop time no new mission starts; those under way finish or run out of their `NPC_MINUTES`. Nobody waits for you: an employee with a question is put aside, and the next request goes on.

It ends with `supervisor/night-<date>.md`: what you must decide first, then what is ready, what did not work and what goes on next night. The program writes it from its log. The questions are the employees' words. Answer one, and the topic goes on next night, or at once with `resume`:

```sh
./supervisor.mjs answer ask-1228082256.landing-page "Call it Lantern"
```

To start it by itself, with `crontab -e`, on a machine that stays on:

```
30 22 * * 1-5 cd /path/to/npc-desks && ./supervisor.mjs night 06:30 >> supervisor/night.log 2>&1
```

## Walls

- **Your files:** nothing from this machine is mounted in the desk, and no key or account goes in.
- **Your machine and network:** the desk has no route out and cannot reach this machine. The only exit is its `-gate` container, which passes TLS to the hosts listed in `desk.sh` and logs each one.
- **Publishing:** the employee is given no account, so it can only write a proposal. You post it, or not.
- **Between desks:** each has its own network and gate, so desks cannot reach each other. Each also has its own host name, or their cookies would log each other out.

`node supervisor_test.mjs` checks how a topic moves from hand to hand. `node test.mjs` checks the gate's parser, its model filter and the filter of events; `blood test` in `npc-helper` checks the rest. The network walls were tried by hand from inside a desk, on Docker 29.1 (27 December 2026); no automatic test covers them yet, and nobody has audited them.

## Limits

- A container shares the kernel of this machine. A micro VM would be a thicker wall.
- The gate checks host names, not content: the employee could send what is on its desk to an allowed host. Give it public work only.
- The model's provider may keep or train on what it reads. That is one more reason for public work only.
- The page you open is served from inside the desk. Treat it like any website, and type no password in it.
- 9 desks at most. The ports only listen on this machine. `DESK_DOMAIN` replaces `localhost` in the addresses; to open them elsewhere, put an HTTPS proxy with a login in front.

## The model

Without a key, employees use one of opencode's free models, which has a small quota.

With an [opencode Go](https://opencode.ai) key, alone in `~/.config/npc-desks/go.key` (or the path in `NPC_KEY_FILE`) and readable by you only, new desks use Iceman Contributor. The key stays in the gate, outside the desk: the gate adds it to each question, lets only the models listed in `gate.mjs` through, and refuses every other address.

## Tools on the desk

An employee is not root and cannot reach the system packages, so a tool for every desk goes in the `Dockerfile`.

For a passing need, it has `try ffmpeg -- ffmpeg -version`: ready-made packages from `cache.nixos.org`, signed and from a pinned list. `try --forget` erases them; so does each start of the desk. They take disk space (often 1 GB, with the list itself), and nothing limits it.

The terminal shows `opencode-native`, the Rust client of opencode, a pinned preview. `NPC_TUI=opencode ./desk.sh start` goes back to the usual one for new desks.

`./upgrade.sh <desk>` moves a desk to a new image with its files and conversations, and keeps a copy in `backups/`.

## Blood, and what is not yet

The rule here is [Blood](https://github.com/anomalyco/blood) wherever it can do the job. On a desk, that is:

- the desktop's server, [sanguine-core](https://github.com/vasilvestre/sanguine-core);
- `npc-helper`, which wakes the employee, follows the missions, carries the port, gives the agent its tools and shows the desk to Work OS;
- `less`, `jq` and `btop`.

The image compiles or downloads them at pinned versions, and tests `npc-helper` with AddressSanitizer on the way. They are young and unaudited, so they only run inside a desk.

**This is not all Blood yet, on purpose.** Two parts stay on Node until Blood's TLS has had an audit:

- `gate.mjs`, which holds the model's key and talks to the provider;
- the Store of Sanguine, which downloads programs and installs them.

The supervisor runs on Node too, on this machine: it was written before the desks moved to Blood. Node also runs the few SQL queries that Blood's SQLite refuses, and `npm` installs opencode and Blood Browser.

## In a window

`npc-helper view` sends pictures of the desk through `docker exec`, and takes keys and clicks back as lines of text. Work OS uses it: [press `v` on an employee](../docs/guide.md#employees-in-a-container).

## Licence

[MIT](../LICENSE), like the rest of Work OS. The image downloads other people's work, each under its own licence.
