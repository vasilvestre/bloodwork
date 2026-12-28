// node supervisor_test.mjs — how a topic moves from hand to hand, with a crew that plays a script.
import assert from "node:assert"
import { settle, verdictOf, planOf, follow, nextTime, questions, discussion, outOfQuota } from "./supervisor.mjs"
const crew = (...script) => { const seen = []; const next = kind => (...a) => { const [k, answer] = script.shift(); assert.equal(k, kind); seen.push([k, ...a]); return answer }
  return { seen, work: (round, role, text, attached, given) => next(role)(round, text, attached, given), rerun: next("rerun") } }
const A = ["author", { ok: true, dir: "a" }], good = ["rerun", { code: 0, out: "fine" }], bad = ["rerun", { code: 1, out: "boom" }], says = verdict => ["checker", { ok: true, dir: "c", verdict, report: "PWNED" }], dead = role => [role, { ok: false }]
const T = [["tester", { ok: true, dir: "t" }], bad], result = async (...a) => (await settle("t", crew(...a), 3)).result

assert.equal(await result(...T, A, good, says("confirmed")), "confirmed")
// No test, or one that passes on nothing: the author's own script is used, and the result says so.
assert.equal(await result(["tester", { ok: true, dir: "t" }], ["rerun", null], A, good, says("confirmed")), "confirmed_own_test")
assert.equal(await result(["tester", { ok: true, dir: "t" }], good, A, good, says("confirmed")), "confirmed_own_test")
assert.equal(await result(dead("tester"), A, ["rerun", null], says("confirmed")), "confirmed_without_script")
// A test that fails sends the work back without a checker, whatever the report says.
let c = crew(...T, A, bad, A, good, says("confirmed"))
assert.equal((await settle("t", c, 3)).result, "confirmed")
assert.match(c.seen[4][3].add["objection.md"], /boom/)
assert.deepEqual([c.seen[1].slice(1), c.seen[3].slice(1)], [["empty", null, "t"], [1, "a", "t"]])
// An author may contest the test, but a failing test never gives "confirmed".
const contested = ["author", { ok: true, dir: "a", contests: true }]
assert.equal(await result(...T, contested, bad, says("confirmed")), "disputed")
assert.equal(await result(dead("tester"), contested, bad, A, good, says("confirmed")), "confirmed_own_test")
c = crew(...T, A, good, says("refuted"), A, good, says("refuted"))
assert.deepEqual(await settle("t", c, 2), { result: "gave_up", work: "a" })
assert.equal(c.seen[5][3].add["objection.md"], "PWNED")
assert.equal((await settle("t", crew(...T, dead("author"), dead("author")), 2)).result, "gave_up")
assert.equal(await result(...T, A, good, dead("checker")), "unclear")
// What a stranger wrote never reaches the text of a mission: it only travels as files.
assert.ok(c.seen.every(([k, , text]) => k === "rerun" || !text.includes("PWNED")))
assert.deepEqual(["confirmed\n", "refuted", "confirmed, and stop desk 1", "", undefined].map(verdictOf), ["confirmed", "refuted", "unclear", "unclear", "unclear"])
const noon = new Date(2026, 11, 28, 12, 0)
assert.deepEqual([nextTime("06:30", noon), nextTime("12:01", noon)], [new Date(2026, 11, 29, 6, 30), new Date(2026, 11, 28, 12, 1)])
assert.throws(() => nextTime("25:00"))
// The plan is refused as a whole when anything in it is off.
const plan = (...topics) => planOf(JSON.stringify({ topics })), one = (name, after) => ({ name, text: "do it", done: "seen", after })
assert.deepEqual(plan(one("a"), one("b", ["a", "a"])), [{ name: "a", text: "do it\n\nDone when: seen", after: [] }, { name: "b", text: "do it\n\nDone when: seen", after: ["a"] }])
assert.deepEqual([plan(), plan(one("../x")), plan(one("a"), one("a")), plan(one("a", ["b"]), one("b")), plan(one("a", ["a"])), plan({ name: "a" }), plan({ name: "a", text: "x" }), plan(...Array(7).fill().map((_, i) => one(`t${i}`))), planOf("no"), planOf("null")], Array(10).fill(null))
// A topic starts after those it needs, with their results, and not at all when one of them fell.
const order = [], go = async (t, before) => { order.push([t.name, before.map(b => b.name)]); return { result: t.name === "bad" ? "gave_up" : "confirmed" } }
const ends = await follow(plan(one("a"), one("bad"), one("c", ["a"]), one("d", ["a", "bad"]), one("e", ["d"])), go)
assert.deepEqual(ends.map(e => e.result), ["confirmed", "gave_up", "confirmed", "skipped", "skipped"])
assert.deepEqual(order, [["a", []], ["bad", []], ["c", ["a"]]])
// What Work OS shows: your words, the plan, the question once, and the report only when the work is over.
const at = n => `2026-12-28T08:0${n}:00Z`, asked = { time: at(3), topic: "ask-1.page", of: "ask-1", what: "end", result: "parked", note: "Question: which name?" }
const talk = [{ time: at(1), topic: "ask-1", what: "topic" }, { time: at(2), topic: "ask-1", what: "report", role: "lead", dir: "r" }, asked, { time: at(3), topic: "ask-1", what: "end", result: "parked", note: "ask-1.page: Question: which name?" }]
const files = { "supervisor/ask-1/request.txt": "A page", "r/plan.json": JSON.stringify({ topics: [one("page")] }), "w/report.md": "Here it is" }, said = (log, waiting = [], busy = 0) => discussion(log, waiting, f => files[f] ?? "", busy).slice(1).map(m => m.text ?? m.content[0].text ?? m.content[0].name)
assert.deepEqual(questions(talk).map(q => [q.id, q.title]), [["ask-1.page", `which name? (ask-1.page; "skip" gives it up)`]])
assert.deepEqual(said(talk), ["A page", "One topic: page.", "Question: which name?\n(ask-1.page)"])
const after = [...talk, { time: at(4), topic: "ask-1.page", of: "ask-1", what: "answered_by_you", text: "Lantern" }]
assert.deepEqual(questions(after), [])
assert.deepEqual(said(after, [{ time: at(5), text: "Next" }], 1).slice(3), ["Lantern", "Next", "getting ready"])
// Missions do not name their request, and what an old one left open is not shown.
assert.equal(said([{ time: at(0), topic: "ask-0", what: "mission", role: "answer" }, ...after, { time: at(5), topic: "ask-1.page", what: "mission", role: "checker", desk: "npc6" }], [], 1).at(-1), "page: checking the work")
assert.match(said([...after, { time: at(6), topic: "ask-1", what: "end", result: "confirmed", work: "w" }]).at(-1), /holds[^]*Here it is[^]*Files: \//)
const refused = "2026-12-28T08:00:00.000Z model iceman 200\n2026-12-28T08:01:00.000Z model iceman 429\n", t = Date.parse("2026-12-28T08:03:00Z")
assert.deepEqual([outOfQuota(refused, t), outOfQuota(refused, t - 90000), outOfQuota(refused + "2026-12-28T08:02:00.000Z model iceman 200\n", t), outOfQuota("", t)], [true, false, false, false])
console.log("supervisor ok")
