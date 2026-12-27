// viewer.mjs <width> <height>: shows this desk to Work OS, through a pipe. Blood Browser listens inside the desk only.
// Out: pictures, each a JPEG after its length in 4 bytes. In: one line per gesture, such as "down 10 20 left 1" or "text bonjour".
import fs from "node:fs"
import { spawn } from "node:child_process"
import readline from "node:readline"

const KEYS = { Enter: 13, Escape: 27, Backspace: 8, Tab: 9, Space: 32, Delete: 46, Insert: 45, Home: 36, End: 35, PageUp: 33, PageDown: 34, Left: 37, Up: 38, Right: 39, Down: 40 }
const TEXT = { Enter: "\r", Tab: "\t", Space: " " }
// One line of Work OS as DevTools commands, none for a line that makes no sense.
export function gesture(line) {
  const at = line.indexOf(" "), verb = at < 0 ? line : line.slice(0, at), rest = at < 0 ? "" : line.slice(at + 1), a = rest.split(" ")
  if (verb === "text") return rest ? [["Input.insertText", { text: rest }]] : []
  const [x, y] = [Number(a[0]), Number(a[1])]
  if (verb === "size") return x >= 200 && y >= 150 && x <= 4000 && y <= 3000 ? [["Emulation.setDeviceMetricsOverride", { width: Math.round(x), height: Math.round(y), deviceScaleFactor: 1, mobile: false }]] : []
  if (verb === "key") {
    const modifiers = Number(a[1]) || 0, name = a[0], letter = [...name].length === 1
    const code = letter ? name.toUpperCase().charCodeAt(0) : name === "F" + +name.slice(1) ? 111 + +name.slice(1) : KEYS[name]
    if (!code) return []
    const key = name === "Space" ? " " : ["Left", "Up", "Right", "Down"].includes(name) ? "Arrow" + name : name
    const k = { key, code: letter ? (/[a-z]/i.test(name) ? "Key" + name.toUpperCase() : "") : key === " " ? "Space" : key, windowsVirtualKeyCode: code, modifiers }
    const text = modifiers & 7 ? undefined : TEXT[name]
    return [["Input.dispatchKeyEvent", { type: text ? "keyDown" : "rawKeyDown", text, ...k }], ["Input.dispatchKeyEvent", { type: "keyUp", ...k }]]
  }
  if (!Number.isFinite(x) || !Number.isFinite(y) || a.length < 2) return []
  if (verb === "move") return [["Input.dispatchMouseEvent", { type: "mouseMoved", x, y, button: a[2] === "left" ? "left" : "none", buttons: a[2] === "left" ? 1 : 0 }]]
  if (verb === "wheel") return [["Input.dispatchMouseEvent", { type: "mouseWheel", x, y, deltaX: Number(a[2]) || 0, deltaY: Number(a[3]) || 0 }]]
  if (verb === "down" || verb === "up") return [["Input.dispatchMouseEvent", { type: verb === "down" ? "mousePressed" : "mouseReleased", x, y, button: ["left", "right", "middle"].includes(a[2]) ? a[2] : "left", clickCount: Number(a[3]) || 1 }]]
  return []
}

async function show(width, height) {
  const { url, token } = JSON.parse(fs.readFileSync("/desk/.sanguine/server.json", "utf8"))
  // ponytail: its own --remote-debugging-pipe fails here ("File exists"), hence a port on the desk's loopback.
  const c = spawn("blood-browser", ["serve", "--cdp", "--port=0", `--window-size=${width},${height}`], { stdio: ["ignore", "pipe", "pipe"] })
  const end = () => { c.kill(); process.exit() }
  c.on("exit", () => process.exit(1)); process.stdout.on("error", end)
  const address = await new Promise(ok => { let log = ""; for (const s of [c.stdout, c.stderr]) s.on("data", d => { const m = (log += d).match(/ws:\/\/[^\s"]+/); if (m) ok(m[0]) }) })
  const ws = new WebSocket(address); await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = () => no(new Error("Blood Browser did not answer")) }); ws.onclose = end
  let n = 0, sessionId; const waits = new Map()
  const cmd = (method, params = {}) => new Promise((ok, no) => { waits.set(++n, [ok, no]); ws.send(JSON.stringify({ id: n, method, params, sessionId })) })
  ws.onmessage = e => {
    const m = JSON.parse(e.data)
    if (m.method === "Page.screencastFrame") {
      const jpeg = Buffer.from(m.params.data, "base64"), size = Buffer.alloc(4); size.writeUInt32BE(jpeg.length)
      // The next picture is asked for once this one has left, so a slow reader is never flooded.
      process.stdout.write(Buffer.concat([size, jpeg]), () => cmd("Page.screencastFrameAck", { sessionId: m.params.sessionId }).catch(() => {}))
    } else if (m.id) { const w = waits.get(m.id); waits.delete(m.id); m.error ? w?.[1](new Error(m.error.message)) : w?.[0](m.result) }
  }
  const { targetId } = await cmd("Target.createTarget", { url: "about:blank" })
  sessionId = (await cmd("Target.attachToTarget", { targetId, flatten: true })).sessionId
  const cast = () => cmd("Page.startScreencast", { format: "jpeg", quality: 80, maxWidth: 4000, maxHeight: 3000 })
  await cmd("Page.enable"); await cmd("Page.navigate", { url: `${url}/?token=${token}` }); await cast()
  let last = Promise.resolve()
  readline.createInterface({ input: process.stdin }).on("line", l => { for (const [m, p] of gesture(l)) last = last.then(() => cmd(m, p)).catch(e => console.error(e.message)) }).on("close", end)
}
if (import.meta.main) show(Number(process.argv[2]) || 1200, Number(process.argv[3]) || 800).catch(e => { console.error(e.message); process.exit(1) })
