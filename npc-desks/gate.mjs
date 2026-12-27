// The only way in and out of the desk. Out: TLS to the hosts in ALLOW, read from the SNI, never decrypted.
// In: the Sanguine port, for the owner's browser. Both sides run this file: "gate" outside, "relay" inside.
import fs from "node:fs"
import http from "node:http"
import net from "node:net"

const pipe = (a, b) => { a.on("error", () => b.destroy()); b.on("error", () => a.destroy()); a.pipe(b).pipe(a) }
const forward = (port, host, to) => net.createServer(c => pipe(c, net.connect(to, host))).listen(port, "0.0.0.0")

// Returns the server name of a TLS ClientHello, null if there is none, undefined if bytes are missing.
export function sni(b) {
  if (b.length && b[0] !== 22) return null
  if (b.length < 5 || b.length < 5 + b.readUInt16BE(3)) return undefined
  try {
    let p = 43; p += 1 + b[p]; p += 2 + b.readUInt16BE(p); p += 1 + b[p]
    const end = p + 2 + b.readUInt16BE(p); p += 2
    while (p < end) {
      const type = b.readUInt16BE(p), len = b.readUInt16BE(p + 2); p += 4
      if (type === 0) return b.toString("latin1", p + 5, p + 5 + b.readUInt16BE(p + 3)).toLowerCase()
      p += len
    }
  } catch {}
  return null
}

// The counter for the model: the desk asks here without a key, and the key is added on the way out.
// Only the models below pass, all free on opencode Go, so an employee can neither read the key nor spend with it.
export const MODELS = ["iceman-contributor-free", "beam-contributor"]
export const counter = (key, upstream = "https://opencode.ai/inference/go/openai/v1") => http.createServer(async (req, res) => {
  const no = (code, message) => { console.log(new Date().toISOString(), "REFUSED", JSON.stringify(message)); res.writeHead(code, { "Content-Type": "application/json", Connection: "close" }); res.end(JSON.stringify({ error: { message } })) }
  try {
    if (req.method !== "POST" || req.url !== "/v1/chat/completions") return no(404, "Only chat completions pass here")
    const parts = []; let size = 0
    for await (const c of req) { size += c.length; if (size > 2e7) return no(413, "Too large"); parts.push(c) }
    let body; try { body = JSON.parse(Buffer.concat(parts)) } catch { return no(400, "Invalid JSON") }
    if (!MODELS.includes(body?.model)) return no(403, "This model is not open to employees")
    const stop = new AbortController(); res.on("close", () => stop.abort())
    const session = req.headers["x-opencode-session"]
    // The body is written again from what was checked, so that both sides read the same model.
    const r = await fetch(`${upstream}/chat/completions`, { method: "POST", redirect: "error", signal: stop.signal, body: JSON.stringify(body), headers: { Authorization: `Bearer ${key()}`, "Content-Type": "application/json", "User-Agent": "npc-desk/1.0", ...(session ? { "x-opencode-session": session } : {}) } })
    console.log(new Date().toISOString(), "model", body.model, r.status)
    res.writeHead(r.status, { "Content-Type": r.headers.get("content-type") || "application/json", ...(r.headers.get("retry-after") ? { "Retry-After": r.headers.get("retry-after") } : {}) })
    for await (const c of r.body ?? []) res.write(c)
    res.end()
  } catch (e) { if (res.headersSent) res.destroy(); else no(502, "The model could not be reached") }
})

function gate() {
  if (process.env.KEY_FILE) counter(() => fs.readFileSync(process.env.KEY_FILE, "utf8").trim()).listen(8080, "0.0.0.0")
  const allow = new Set(process.env.ALLOW.split(" ").filter(Boolean))
  forward(Number(process.env.PORT), process.env.DESK, Number(process.env.PORT))
  net.createServer(c => {
    let buf = Buffer.alloc(0)
    c.on("error", () => {}); c.setTimeout(10000, () => c.destroy())
    c.on("data", function read(d) {
      buf = Buffer.concat([buf, d])
      const name = buf.length > 20000 ? null : sni(buf)
      if (name === undefined) return
      c.off("data", read); c.pause()
      const ok = allow.has(name)
      console.log(new Date().toISOString(), ok ? "ok     " : "REFUSED", JSON.stringify(name))
      if (!ok) return c.destroy()
      c.setTimeout(0)
      const s = net.connect(443, name); s.write(buf); pipe(c, s)
    })
  }).listen(443, "0.0.0.0")
}
if (import.meta.main) {
  if (process.argv[2] === "gate") gate()
  else forward(Number(process.env.PORT), "127.0.0.1", Number(process.env.PORT) + 1)
}
