// What happens to each mission, one JSON line per event, in /desk/.events.jsonl. The format is in the README; desk.sh reads it.
// events.mjs received|started|failed <mission> [note]    events.mjs follow <mission> <session>
import fs from "node:fs"
import { execFile } from "node:child_process"

const FILE = "/desk/.events.jsonl", SESSIONS = "/desk/.sessions"
const french = /^fr/i.test(process.env.NPC_LANGUAGE || "")
const sleep = s => new Promise(r => setTimeout(r, s * 1000))
export const opencode = (method, path, body) => new Promise((ok, no) => execFile("opencode", ["api", method, path, ...(body ? ["-d", JSON.stringify(body)] : [])], { maxBuffer: 1e9 }, (e, out) => {
  if (e) return no(e)
  try { ok(out.trim() ? JSON.parse(out).data : null) } catch (x) { no(x) }
}))
// The error that ended the last turn, null when it went well. opencode lists the newest message first.
export function failure(messages) {
  const last = messages[0]
  if (last?.type !== "idle" || last.outcome !== "failed") return null
  const minutes = Math.ceil(last.error?.retryAfterMs / 60000)
  if (last.error?.type === "provider.free-limit" && minutes) return french ? `mon quota gratuit est épuisé. Réécris-moi dans environ ${minutes} minutes.` : `my free quota is used up. Write to me again in about ${minutes} minutes.`
  return last.error?.message || (french ? "erreur inconnue" : "unknown error")
}

// Quotes, backslashes and control characters go, so that a line can be checked with one pattern on the other side.
export const line = (mission, event, note = "", time = new Date()) => JSON.stringify({ v: 1, time: time.toISOString(), mission, event, note: note.replace(/["\\\s\p{C}]+/gu, " ").trim().slice(0, 300) })
const lines = file => { try { return fs.readFileSync(file, "utf8").split("\n").filter(Boolean) } catch { return [] } }
const last = mission => lines(FILE).map(l => JSON.parse(l)).findLast(e => e.mission === mission)?.event
export function emit(mission, event, note) { if (last(mission) !== event) fs.appendFileSync(FILE, line(mission, event, note) + "\n") }
export const missionOf = session => lines(SESSIONS).map(l => l.split(" ")).findLast(([id]) => id === session)?.[1]
// Missions that had begun and not ended, such as after a restart of the desk.
export const unfinished = () => lines(SESSIONS).map(l => l.split(" ")).filter(([, m]) => last(m) === "started")

export async function settled(mission, session) {
  const why = failure(await opencode("GET", `/api/session/${session}/message`))
  if (why) emit(mission, "failed", why)
  else if (fs.existsSync(`/desk/${mission}/report.md`)) emit(mission, "report_ready")
  else emit(mission, "needs_you", "stopped without a report")
}
export async function follow(mission, session) {
  // A long wait may be cut, so it is asked again. Only quick failures in a row count.
  for (let bad = 0; bad < 20;) {
    const from = Date.now(); await sleep(1)
    try { await opencode("POST", `/api/experimental/session/${session}/wait`); return await settled(mission, session) }
    catch { bad = Date.now() - from > 30000 ? 0 : bad + 1; await sleep(2) }
  }
  emit(mission, "failed", "opencode does not answer")
}

if (import.meta.main) {
  const [what, mission, rest] = process.argv.slice(2)
  if (what === "follow") { fs.appendFileSync(SESSIONS, `${rest} ${mission}\n`); emit(mission, "started"); await follow(mission, rest) }
  else emit(mission, what, rest)
}
