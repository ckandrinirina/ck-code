// Which project this session is in, and its scripts. Read by register.tsx and chat.ts.

import type { EngineInterface } from "claude-code";

import { isLiteLayout } from "./logic";
import type { ProjectKind } from "./logic";

// Kept word for word in both plugins' mods. The project is the nearest folder, from the
// session's cwd up, holding _ck-code-lite/, _ck-code/ or a pre-v8 tasks/ (see preV8Marker) — never past the repository's top (.git) — so a
// shell cd into a subfolder keeps the band, the routing and the guards.
export async function projectRoot($: EngineInterface): Promise<string> {
  const cwd = await $.session.cwd();
  for (let dir = cwd; ;) {
    if (
      (await $.fs.exists(`${dir}/_ck-code-lite`)) ||
      (await $.fs.exists(`${dir}/_ck-code`)) ||
      (await preV8Marker($, dir))
    )
      return dir;
    const up = dir.replace(/\/[^/]+$/, "");
    if ((await $.fs.exists(`${dir}/.git`)) || up === dir || up === "")
      return cwd;
    dir = up;
  }
}

// A pre-v8 project keeps tasks/ and docs/ at its root. A bare tasks/ or docs/ folder is
// every monorepo package's own, so it counts only with a stamp, a lite plan or a plan's
// epics folder beside it.
async function preV8Marker($: EngineInterface, dir: string): Promise<boolean> {
  if (
    (await $.fs.exists(`${dir}/tasks/VERSION.md`)) ||
    (await $.fs.exists(`${dir}/tasks/PLAN.md`))
  )
    return true;
  if (!(await $.fs.exists(`${dir}/tasks`))) return false;
  for (const entry of await $.fs.list(`${dir}/tasks`)) {
    if (entry.kind === "dir" && (await $.fs.exists(`${dir}/tasks/${entry.name}/epics`)))
      return true;
  }
  return false;
}

// A lite layout (isLiteLayout, shared with ck-code-lite's mod and the skills' plugin guards)
// is ck-code-lite's, and that plugin owns it. Otherwise a ck-code project has a stamp,
// _ck-code/docs/architecture, _ck-code/docs/specs or a _ck-code/tasks/<plan>/epics. Each
// marker is its current path or the pre-v8 root one, so a project not yet moved keeps its
// owner until /ck-code:migrate moves it.
export async function projectKind($: EngineInterface): Promise<ProjectKind> {
  const root = await projectRoot($);
  const preV8 = await preV8Marker($, root);
  const either = async (now: string, before: string) =>
    (await $.fs.exists(`${root}/${now}`)) ||
    (preV8 && (await $.fs.exists(`${root}/${before}`)));
  const stamp = await either("_ck-code/tasks/VERSION.md", "tasks/VERSION.md");
  const architectureDir = await either("_ck-code/docs/architecture", "docs/architecture");
  const lite = isLiteLayout({
    stamp,
    plan: await either("_ck-code-lite/tasks/PLAN.md", "tasks/PLAN.md"),
    architectureDir,
    // a root docs/ARCHITECTURE.md is the project's own: a pre-1.28 lite project is caught by its plan
    architectureDoc: await $.fs.exists(`${root}/_ck-code-lite/docs/ARCHITECTURE.md`),
  });
  if (lite) return "lite";
  if (stamp || architectureDir) return "code";
  if (await either("_ck-code/docs/specs", "docs/specs")) return "code";
  for (const tasks of ["_ck-code/tasks", "tasks"]) {
    if (!(await $.fs.exists(`${root}/${tasks}`))) continue;
    for (const entry of await $.fs.list(`${root}/${tasks}`)) {
      if (entry.kind === "dir" && (await $.fs.exists(`${root}/${tasks}/${entry.name}/epics`)))
        return "code";
    }
  }
  return "none";
}

export async function script(
  $: EngineInterface,
  name: string,
  args: readonly string[],
  timeoutMs = 60_000,
) {
  return $.process.run([`${$.plugin.root}/scripts/${name}`, ...args], {
    cwd: await projectRoot($),
    timeoutMs,
  });
}
