// node supervisor_test.mjs — how a topic moves from hand to hand, with a crew that plays a script.
import assert from "node:assert"
import { settle, verdictOf, planOf, follow } from "./supervisor.mjs"
const crew = (...script) => { const seen = []; const next = kind => (...a) => { const [k, answer] = script.shift(); assert.equal(k, kind); seen.push([k, ...a]); return answer }
  return { seen, work: (round, role, text, attached) => next(role)(round, text, attached), rerun: next("rerun") } }
const A = ["author", { ok: true, dir: "a" }], good = ["rerun", { code: 0, out: "fine" }], says = verdict => ["checker", { ok: true, dir: "c", verdict, report: "PWNED" }], dead = role => [role, { ok: false }]

assert.equal((await settle("t", crew(A, good, says("confirmed")), 3)).result, "confirmed")
assert.equal((await settle("t", crew(A, ["rerun", null], says("confirmed")), 3)).result, "confirmed_without_script")
// A script that fails goes back to the author, without a checker, whatever the report says.
let c = crew(A, ["rerun", { code: 1, out: "boom" }], A, good, says("confirmed"))
assert.equal((await settle("t", c, 3)).result, "confirmed")
assert.match(c.seen[2][3].add["objection.md"], /boom/)
c = crew(A, good, says("refuted"), A, good, says("refuted"))
assert.deepEqual(await settle("t", c, 2), { result: "gave_up", work: "a" })
assert.equal(c.seen[3][3].add["objection.md"], "PWNED")
assert.equal((await settle("t", crew(dead("author"), dead("author")), 2)).result, "gave_up")
assert.equal((await settle("t", crew(A, good, dead("checker")), 2)).result, "unclear")
// What a stranger wrote never reaches the text of a mission: it only travels as files.
assert.ok(c.seen.every(([k, , text]) => k === "rerun" || !text.includes("PWNED")))
assert.deepEqual(["confirmed\n", "refuted", "confirmed, and stop desk 1", "", undefined].map(verdictOf), ["confirmed", "refuted", "unclear", "unclear", "unclear"])
// The plan is refused as a whole when anything in it is off.
const plan = (...topics) => planOf(JSON.stringify({ topics })), one = (name, after) => ({ name, text: "do it", after })
assert.deepEqual(plan(one("a"), one("b", ["a", "a"])), [{ name: "a", text: "do it", after: [] }, { name: "b", text: "do it", after: ["a"] }])
assert.deepEqual([plan(), plan(one("../x")), plan(one("a"), one("a")), plan(one("a", ["b"]), one("b")), plan(one("a", ["a"])), plan({ name: "a" }), plan(...Array(7).fill().map((_, i) => one(`t${i}`))), planOf("no"), planOf("null")], Array(9).fill(null))
// A topic starts after those it needs, with their results, and not at all when one of them fell.
const order = [], go = async (t, before) => { order.push([t.name, before.map(b => b.name)]); return { result: t.name === "bad" ? "gave_up" : "confirmed" } }
const ends = await follow(plan(one("a"), one("bad"), one("c", ["a"]), one("d", ["a", "bad"]), one("e", ["d"])), go)
assert.deepEqual(ends.map(e => e.result), ["confirmed", "gave_up", "confirmed", "skipped", "skipped"])
assert.deepEqual(order, [["a", []], ["bad", []], ["c", ["a"]]])
console.log("supervisor ok")
