// Wakes the employee when the boss writes in the journal. Without it, an employee who is done reads nothing any more.
import fs from "node:fs"
import { opencode, failure, missionOf, unfinished, emit, follow, settled } from "./events.mjs"

export const ask = text => `Your boss wrote this in the journal of your desk:\n\n${text}\n\nAnswer with desk_say, in ${process.env.NPC_LANGUAGE || "English"}, in short plain sentences. If it asks for work, do it on your desk and say when you are done. If you cannot, say why. Your usual limits still hold: no account, and only GitHub, npm, the Nix packages and the model are reachable. If you miss a tool, \`try ffmpeg -- ffmpeg -version\` runs a command with a package that is not installed (names from nixpkgs).`
// What the desk itself says in the journal. The employee speaks any language, these lines only two.
const french = /^fr/i.test(process.env.NPC_LANGUAGE || "")
const cannot = why => french ? `Je n'ai pas pu répondre : ${why}` : `I could not answer: ${why}`
const sleep = s => new Promise(r => setTimeout(r, s * 1000))
async function desk(route, body, who) {
  const { url, token } = JSON.parse(fs.readFileSync("/desk/.sanguine/server.json", "utf8"))
  const r = await fetch(`${url}/api/agent/${route}`, { method: "POST", headers: { Authorization: `Bearer ${token}`, "X-Agent": who, "Content-Type": "application/json" }, body: JSON.stringify(body) })
  const out = await r.json(); if (!r.ok) throw new Error(out.error); return out
}
async function wake(text) {
  let id = (await opencode("GET", "/api/session")).sort((a, b) => b.time.updated - a.time.updated)[0]?.id
  const mission = id && missionOf(id)
  if (mission) emit(mission, "started")
  if (id) await opencode("POST", `/api/session/${id}/prompt`, { text: ask(text) })
  else {
    // Nobody at the desk yet: the employee arrives in a terminal you can see.
    fs.writeFileSync("/tmp/message", ask(text))
    const { terminal } = await desk("open", { app: "terminal", space: 1 }, "npc")
    await desk("run", { terminal, command: `client "$(cat /tmp/message)"`, wait: 1 }, "npc")
    for (let i = 0; i < 30 && !id; i++) { await sleep(1); id = (await opencode("GET", "/api/session"))[0]?.id }
    if (!id) throw new Error(french ? "opencode n'a pas démarré" : "opencode did not start")
  }
  await sleep(1)
  await opencode("POST", `/api/experimental/session/${id}/wait`)
  const why = failure(await opencode("GET", `/api/session/${id}/message`))
  if (mission) await settled(mission, id)
  if (why) await desk("say", { text: cannot(why) }, "npc")
}

if (import.meta.main) {
  let first = true
  for (const [id, mission] of unfinished()) follow(mission, id)
  for (;;) {
    try {
      const mail = await desk("inbox", { wait: first ? 0 : 50 }, "waker")
      // What was written before this start has been dealt with.
      if (first) { first = false; continue }
      const text = mail.filter(m => m.by === "toi").map(m => m.text).join("\n")
      // Not awaited: a message sent while the employee works reaches it at once.
      if (text) wake(text).catch(e => desk("say", { text: cannot(e.message.split("\n")[0]) }, "npc").catch(() => {}))
    } catch { await sleep(1) }
  }
}
