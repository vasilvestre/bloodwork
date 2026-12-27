// node test.mjs — the gate decides on this parser, so it must never guess.
import tls from "node:tls"
import net from "node:net"
import assert from "node:assert"
import http from "node:http"
import { sni, counter } from "./gate.mjs"
import { failure, line } from "./events.mjs"
import { execFileSync } from "node:child_process"
assert.equal(failure([{ type: "idle", outcome: "failed", error: { message: "limit" } }, { type: "assistant" }]), "limit")
assert.equal(failure([{ type: "idle", outcome: "done" }]), null)
assert.equal(failure([]), null)
assert.match(failure([{ type: "idle", outcome: "failed", error: { type: "provider.free-limit", message: "x", retryAfterMs: 61000 } }]), /about 2 minutes/)
// desk.sh only passes on lines that fit its pattern. A hostile note must neither break out of it nor be lost.
const feed = l => execFileSync("./desk.sh", ["check-events", "npc1"], { input: l + "\n", encoding: "utf8" })
const at = new Date(0), sent = line("fix-login", "failed", 'a "quoted"\n\u001b[31m \\ é', at)
assert.equal(feed(sent), '{"v":1,"desk":"npc1","time":"1970-01-01T00:00:00.000Z","mission":"fix-login","event":"failed","note":"a quoted [31m é"}\n')
assert.equal(feed(sent.replace("failed", "paid")) + feed(sent.replace("fix-login", "../x")) + feed('{"v":1,"\u001b[31m'), "")
console.log("events ok")
let left = 2; const done = () => --left || process.exit()
const s = net.createServer(c => c.once("data", b => {
  assert.equal(sni(b), "github.com")
  assert.equal(sni(b.subarray(0, 40)), undefined)
  assert.equal(sni(Buffer.from("GET / HTTP/1.1")), null)
  assert.equal(sni(Buffer.concat([b.subarray(0, 5), Buffer.alloc(b.length - 5, 255)])), null)
  console.log("sni ok"); done()
})).listen(0, () => tls.connect({ port: s.address().port, servername: "github.com" }).on("error", () => {}))

import { gesture } from "./viewer.mjs"
assert.deepEqual(gesture("text a  b "), [["Input.insertText", { text: "a  b " }]])
assert.equal(gesture("key c 2")[0][1].windowsVirtualKeyCode, 67)
assert.equal(gesture("key Up 0")[0][1].key, "ArrowUp")
assert.equal(gesture("key Enter 0")[0][1].text, "\r")
assert.deepEqual([gesture("down x 3 left 1"), gesture("nope 1 2"), gesture("size 9 9"), gesture("key Nope 0"), gesture("")], [[], [], [], [], []])

// The counter adds the key, lets only the open models through, and never shows the key to the desk.
const seen = []
const up = http.createServer(async (q, r) => { let b = ""; for await (const c of q) b += c; seen.push([q.url, q.headers.authorization, JSON.parse(b).model]); r.end("data: ok\n\n") }).listen(0, "127.0.0.1", () => {
  const g = counter(() => "secret", `http://127.0.0.1:${up.address().port}`).listen(0, "127.0.0.1", async () => {
    const ask = async (path, body) => { const r = await fetch(`http://127.0.0.1:${g.address().port}${path}`, { method: "POST", headers: { Authorization: "Bearer mine" }, body }); return [r.status, await r.text(), JSON.stringify([...r.headers])] }
    const good = await ask("/v1/chat/completions", '{"model":"beam-contributor"}')
    const refused = [await ask("/v1/chat/completions", '{"model":"gpt-6-sol"}'), await ask("/v1/chat/completions", '{"model":"gpt-6-sol","model":"x"}'), await ask("/v1/usage", '{"model":"beam-contributor"}'), await ask("/v1/chat/completions", "no")]
    assert.deepEqual([good[0], good[1]], [200, "data: ok\n\n"])
    assert.deepEqual(refused.map(r => r[0]), [403, 403, 404, 400])
    assert.deepEqual(seen, [["/chat/completions", "Bearer secret", "beam-contributor"]])
    assert.ok(![good, ...refused].flat().join().includes("secret"))
    console.log("counter ok"); g.close(); up.close(); done()
  })
})
