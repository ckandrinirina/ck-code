// What this chat works on, read from the story and epic files: its name (title.ts) and its
// Summary panel (summary.tsx). Reads only; the files stay the source of truth.

import type { EngineInterface } from "claude-code";

import { block, boxes, joined, named, plain, section } from "./chat-text";
import type { ChatName, Summary } from "./chat-text";
import { parseState } from "./logic";
import { projectKind, projectRoot, script } from "./project";

export type Target = { kind: "story"; ids: string[] } | { kind: "epic"; epic: string };

// The story or epic a command names. A story path holds a date, `2026-01-01_billing`, that must
// not read as an id.
export function targetOf(args: string): Target | undefined {
  const path = /epics\/(\d{2})_[^/\s]*(?:\/stories\/(\d{2})_)?/.exec(args);
  if (path)
    return path[2]
      ? { kind: "story", ids: [`${path[1]}-${path[2]}`] }
      : { kind: "epic", epic: path[1] ?? "" };
  const epic = /--epic[ =]+(\d{1,2})\b/.exec(args);
  if (epic) return { kind: "epic", epic: (epic[1] ?? "").padStart(2, "0") };
  const ids = args.match(/(?<![\d-])\d{2}-\d{2}(?![\d-])/g);
  if (ids) return { kind: "story", ids: [...new Set(ids)] };
  return /^\d{1,2}$/.test(args) ? { kind: "epic", epic: args.padStart(2, "0") } : undefined;
}

// `story/02-03-login`, `fix/02-03-login`, `epic/02-payments` (references/branch-topology.md).
export function branchTarget(branch: string): Target | undefined {
  const story = /^(?:story|fix)\/(\d{2})-(\d{2})(?!\d)/.exec(branch);
  if (story) return { kind: "story", ids: [`${story[1]}-${story[2]}`] };
  const epic = /^epic\/(\d{2})(?!\d)/.exec(branch);
  return epic ? { kind: "epic", epic: epic[1] ?? "" } : undefined;
}

// One frontmatter value, unquoted; "" when absent.
export function field(md: string, key: string): string {
  const head = /^---\r?\n([\s\S]*?)\r?\n---/.exec(md)?.[1] ?? "";
  const line = head.split(/\r?\n/).find((l) => l.startsWith(`${key}:`));
  return (line ?? "").slice(key.length + 1).trim().replace(/^(["'])(.*)\1$/, "$2");
}

function list(value: string): string[] {
  return value.replace(/^\[|\]$/g, "").split(",").map((v) => v.trim()).filter((v) => v !== "");
}

const GLYPH: Readonly<Record<string, string>> = {
  done: "✓",
  "in-progress": "◐",
  bug: "✗",
  skip: "–",
};

function storyLine(md: string): string {
  const status = field(md, "status");
  return `- ${GLYPH[status] ?? "○"} **${field(md, "id")}** ${field(md, "title")}${status === "todo" ? "" : ` · ${status}`}`;
}

export function storySummary(md: string): Summary {
  const waits = list(field(md, "blocked_by"));
  const files = list(field(md, "files"));
  const facts = [
    `**Status** ${field(md, "status") || "todo"}`,
    field(md, "size") && `**Size** ${field(md, "size")}`,
    waits.length > 0 && `**After** ${waits.join(", ")}`,
    field(md, "issue") && `**Issue** #${field(md, "issue")}`,
    field(md, "pr") && `**PR** #${field(md, "pr")}`,
  ].filter((f) => f);
  return {
    title: `Story ${field(md, "id")} · ${field(md, "title")}`,
    markdown: joined([
      facts.join(" · "),
      // A story sent back by `fix`: the bug comes first, its fix plan inside.
      field(md, "status") === "bug" ? block("Bug to fix", section(md, "Bug Report")) : "",
      block("What it does", section(md, "Description")),
      boxes("Acceptance criteria", section(md, "Acceptance Criteria")),
      boxes("Steps", section(md, "Implementation Tasks")),
      block("Files", files.map((f) => `- \`${f}\``).join("\n")),
    ]),
  };
}

export function epicSummary(md: string, stories: readonly string[]): Summary {
  const counted = stories.filter((s) => field(s, "status") !== "skip");
  const done = counted.filter((s) => field(s, "status") === "done").length;
  return {
    title: `Epic ${field(md, "epic")} · ${field(md, "title")}`,
    markdown: joined([
      field(md, "description"),
      block("What it does", section(md, "Description")),
      block("Goals", section(md, "Goals")),
      block(`Stories (${done}/${counted.length} done)`, stories.map(storyLine).join("\n")),
      boxes("Acceptance criteria", section(md, "Acceptance Criteria")),
      block("Out of scope", section(md, "Out of Scope")),
    ]),
  };
}

// ---- the plan files -------------------------------------------------------------------

async function dirs($: EngineInterface, path: string): Promise<string[]> {
  if (!(await $.fs.exists(path))) return [];
  return (await $.fs.list(path)).filter((e) => e.kind === "dir").map((e) => e.name);
}

// An epic number is unique across every plan (references/data-model.md).
async function epicDir($: EngineInterface, root: string, epic: string): Promise<string | undefined> {
  const tasks = `${root}/_ck-code/tasks`;
  for (const plan of await dirs($, tasks)) {
    const found = (await dirs($, `${tasks}/${plan}/epics`)).find((d) => d.startsWith(`${epic}_`));
    if (found) return `${tasks}/${plan}/epics/${found}`;
  }
  return undefined;
}

async function storyFiles($: EngineInterface, dir: string): Promise<string[]> {
  if (!(await $.fs.exists(`${dir}/stories`))) return [];
  return (await $.fs.list(`${dir}/stories`))
    .map((e) => e.name)
    .filter((n) => /^\d{2}_.*\.md$/.test(n))
    .sort()
    .map((n) => `${dir}/stories/${n}`);
}

async function readStory($: EngineInterface, root: string, id: string): Promise<string | undefined> {
  const [epic = "", story = ""] = id.split("-");
  const dir = await epicDir($, root, epic);
  if (!dir) return undefined;
  const file = (await storyFiles($, dir)).find((f) => f.includes(`/stories/${story}_`));
  return file === undefined ? undefined : String(await $.fs.read(file));
}

async function readEpic($: EngineInterface, root: string, epic: string) {
  const dir = await epicDir($, root, epic);
  if (!dir || !(await $.fs.exists(`${dir}/EPIC.md`))) return undefined;
  return { dir, md: String(await $.fs.read(`${dir}/EPIC.md`)) };
}

async function currentTarget($: EngineInterface, root: string): Promise<Target | undefined> {
  const ran = await $.process.run(["git", "branch", "--show-current"], {
    cwd: root,
    timeoutMs: 5000,
  });
  return ran.exitCode === 0 ? branchTarget(ran.stdout.trim()) : undefined;
}

// The story the next recommended command names (`ck-view state`).
async function nextTarget($: EngineInterface): Promise<Target | undefined> {
  const state = parseState((await script($, "ck-view.sh", ["state"])).stdout);
  return state === null ? undefined : targetOf(state.recommend.split(" — ")[0] ?? "");
}

// ---- the chat's name ------------------------------------------------------------------

// The last story or epic a command of this chat named: what the Summary button shows.
let chatTarget: Target | undefined;

async function targetName($: EngineInterface, root: string, t: Target): Promise<string | null> {
  if (t.kind === "epic") {
    const epic = await readEpic($, root, t.epic);
    return epic ? `Epic ${t.epic} · ${field(epic.md, "title")}` : null;
  }
  const [first = ""] = t.ids;
  const md = await readStory($, root, first);
  if (md === undefined) return null;
  const more = t.ids.length > 1 ? ` +${t.ids.length - 1}` : "";
  return `E${first.replace("-", "-S")}${more} · ${field(md, "title")}`;
}

async function verifyName($: EngineInterface, root: string, args: string): Promise<string | null> {
  const t = targetOf(args);
  if (t) return named("Verify", ((await targetName($, root, t)) ?? "").replace(" · ", " "));
  const plan = /tasks\/([^/\s]+)/.exec(args)?.[1];
  if (plan) return named("Verify", plain(plan));
  const plans = await dirs($, `${root}/_ck-code/tasks`);
  return plans.length === 1 ? named("Verify", plain(plans[0] ?? "")) : null;
}

export async function chatName(
  $: EngineInterface,
  skill: string,
  args: string,
  isLater: boolean,
): Promise<ChatName> {
  const root = await projectRoot($);
  const t = targetOf(args);
  if (t && ["build", "fix", "verify"].includes(skill)) chatTarget = t;
  switch (skill) {
    case "build": {
      if (t) return targetName($, root, t);
      // At the prompt itself the branch is still the last story's.
      const now = isLater ? await currentTarget($, root) : undefined;
      if (!now) {
        if (!isLater) chatTarget = undefined;
        return undefined;
      }
      chatTarget = now;
      return targetName($, root, now);
    }
    case "fix":
      return t
        ? named("Fix", ((await targetName($, root, t)) ?? "").replace(" · ", " "))
        : named("Fix", args);
    case "verify":
      return verifyName($, root, args);
    case "plan":
      return named("Plan", args);
    case "design":
      return named("Design", args);
    case "spec":
      return named("Spec", args);
    default:
      return null;
  }
}

// ---- the Summary panel ----------------------------------------------------------------

// Named in the arguments, else what this chat works on, else the branch's, else the next story.
export async function loadSummary(
  $: EngineInterface,
  args: string,
): Promise<Summary | string> {
  if ((await projectKind($)) !== "code")
    return "Not a ck-code project here (no _ck-code/ folder). Run /ck-code:init.";
  const root = await projectRoot($);
  const asked = targetOf(args);
  if (args !== "" && !asked)
    return "Usage: /ck-summary [EE-SS | NN] — a story id or an epic number; nothing for this chat's own.";
  const t = asked ?? chatTarget ?? (await currentTarget($, root)) ?? (await nextTarget($));
  if (!t) return "No story in progress or ready. Name one: /ck-summary 02-03, or an epic: /ck-summary 02.";
  if (t.kind === "epic") {
    const epic = await readEpic($, root, t.epic);
    if (!epic) return `No epic ${t.epic} in _ck-code/tasks/.`;
    const stories = await Promise.all(
      (await storyFiles($, epic.dir)).map(async (f) => String(await $.fs.read(f))),
    );
    return epicSummary(epic.md, stories);
  }
  const found: Summary[] = [];
  for (const id of t.ids) {
    const md = await readStory($, root, id);
    if (md !== undefined) found.push(storySummary(md));
  }
  const [one] = found;
  if (!one) return `No story ${t.ids.join(", ")} in _ck-code/tasks/.`;
  return found.length === 1
    ? one
    : {
        title: `${found.length} stories`,
        markdown: found.map((s) => `# ${s.title}\n\n${s.markdown}`).join("\n\n---\n\n"),
      };
}
