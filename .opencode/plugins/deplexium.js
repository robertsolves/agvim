// installed by `dplex init --agents`; refresh with `dplex init --agents --update`
// Deplexium in opencode, which has no hook settings: this plugin runs the three hooks.
// With each request: the places the request is about and what they are linked to (`dplex hook prompt`).
// After an edit: what the changed lines are linked to, which places elsewhere may have to follow, and a larger edit as it
// now stands, to read over (`dplex hook edited`).
// When the agent has finished: the linked places it left as they were, sent to it as one more message, at most one a
// request (`dplex hook done`).
// `dplex` is told the model: one it was not shown to help hears of links alone, after its edits.
// It says nothing when `dplex` is missing, fails or takes longer than five seconds.
import { spawn } from "node:child_process"

/** The output of `dplex <args>` given `stdin`, or "" when there is none to use. */
function dplex(args, stdin, cwd) {
  return new Promise((done) => {
    let out = ""
    let child
    try {
      child = spawn("dplex", args, { cwd, stdio: ["pipe", "pipe", "ignore"] })
    } catch {
      return done("")
    }
    const timer = setTimeout(() => {
      child.kill()
      done("")
    }, 5000)
    const end = (text) => {
      clearTimeout(timer)
      done(text)
    }
    child.on("error", () => end(""))
    child.stdout.on("data", (d) => (out += d))
    child.on("close", (code) => end(code === 0 ? out.trim() : ""))
    child.stdin.on("error", () => {})
    child.stdin.end(stdin)
  })
}

let lastTime = 0
let count = 0
/** An id for a message part, in opencode's own form, so that it sorts after the parts the user wrote. */
function partId() {
  const now = Date.now()
  count = now === lastTime ? count + 1 : 1
  lastTime = now
  const time = (BigInt(now) * 0x1000n + BigInt(count)).toString(16).padStart(12, "0").slice(-12)
  const chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
  let tail = ""
  for (let i = 0; i < 14; i++) tail += chars[Math.floor(Math.random() * 62)]
  return `prt_${time}${tail}`
}

/** The tools that may write a file, and `read`, as a page the agent has opened is not named to it again at the end. */
const WATCHED = new Set(["read", "edit", "write", "multiedit", "patch", "apply_patch", "bash"])

/** Per session, since the person's last request: who answers it (agent, model, effort), and whether the turn is over. */
const turns = new Map()

export const Deplexium = async ({ client, directory }) => ({
  "chat.message": async (input, output) => {
    const asked = output.parts
      .filter((p) => p.type === "text" && !p.synthetic)
      .map((p) => p.text)
      .join("\n")
      .trim()
    if (!asked) return
    turns.set(input.sessionID, { agent: input.agent, model: input.model, variant: input.variant, over: false })
    const note = await dplex(["hook", "prompt"], JSON.stringify({ prompt: asked, session_id: input.sessionID, model: input.model?.modelID }), directory)
    if (!note) return
    output.parts.push({ id: partId(), sessionID: input.sessionID, messageID: output.message.id, type: "text", text: note, synthetic: true })
  },
  "tool.execute.after": async (input, output) => {
    if (!WATCHED.has(input.tool)) return
    // `dplex` sees on disk what was written. The edit says which files the step was about, and gives the lines of one
    // that Git does not follow.
    const args = input.args ?? {}
    const edit = { ...args, file_path: args.filePath, new_string: args.newString, edits: (args.edits ?? []).map((e) => ({ new_string: e.newString })) }
    const event = { session_id: input.sessionID, model: turns.get(input.sessionID)?.model?.modelID, tool_name: input.tool, tool_input: edit }
    const said = await dplex(["hook", "edited"], JSON.stringify(event), directory)
    if (!said) return
    try {
      const note = JSON.parse(said)?.hookSpecificOutput?.additionalContext
      if (note && typeof output.output === "string") output.output += `\n\n${note}`
    } catch {}
  },
  event: async ({ event }) => {
    const id = event.properties?.sessionID
    const turn = turns.get(id)
    if (!turn || turn.over || !["session.idle", "session.error"].includes(event.type)) return
    turn.over = true
    // After an error, or when the person stopped it, the agent is not sent back.
    if (event.type === "session.error") return
    try {
      const note = JSON.parse((await dplex(["hook", "done"], JSON.stringify({ hook_event_name: "Stop", session_id: id, model: turn.model?.modelID }), directory)) || "{}").reason
      // A subagent's session has a parent, which has gone on with its answer already.
      if (!note || (await client.session.get({ path: { id } })).data?.parentID) return
      await client.session.promptAsync({ path: { id }, body: { agent: turn.agent, model: turn.model, variant: turn.variant, parts: [{ type: "text", text: note, synthetic: true }] } })
    } catch {}
  },
})
