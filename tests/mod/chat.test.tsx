import { expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'
import type { On } from 'claude-code'

import { branchTarget, epicSummary, storySummary, targetOf } from '../../hooks/mod/chat'
import { detail, isOurTitle, parseCommand, section } from '../../hooks/mod/chat-text'

const EPIC = '/p/_ck-code/tasks/2026-01-01_billing/epics/02_payments'
const story = (id: string, title: string, status = 'todo', more = '') => `---
id: ${id}
title: ${title}
epic: 02
status: ${status}
size: S
blocked_by: [01-01]
files: [src/login.ts, src/session.ts]
issue:
pr:
---

# Story ${id}: ${title}

## Description

People sign in with an email.

## Acceptance Criteria

- [x] A wrong password is refused
- [ ] A session lasts a day

## Implementation Tasks

1. [ ] Write the form

## Technical Notes

Private detail.
${more}`
const FILES: Record<string, string> = {
  [`${EPIC}/EPIC.md`]: '---\nepic: 02\ntitle: Payments\ndescription: Take money\n---\n\n## Goals\n\n- Get paid\n',
  [`${EPIC}/stories/03_login.md`]: story('02-03', 'Login form'),
  [`${EPIC}/stories/04_logout.md`]: story('02-04', 'Logout', 'done'),
}

type Host = { branch: string; entry: string; opened: unknown[]; toasts: string[]; isPlaced: boolean }
function project(on: On, over: Partial<Host> = {}): Host {
  const host: Host = { branch: 'main', entry: 'cli', opened: [], toasts: [], isPlaced: true, ...over }
  mock.clock(on)
  mock.store(on)
  const under = (dir: string) => Object.keys(FILES).filter((f) => f.startsWith(`${dir}/`))
  on('session.cwd', () => ({ value: '/p' }))
  on('env.get', (_$, e) => ({ value: e.name === 'CLAUDE_CODE_ENTRYPOINT' ? host.entry : undefined }))
  on('fs.exists', (_$, e) => ({
    value: e.path in FILES || under(e.path).length > 0 || e.path === '/p/_ck-code/docs/architecture',
  }))
  on('fs.read', (_$, e) => ({ value: FILES[e.path] ?? '' }) as never)
  on('fs.list', (_$, e) => ({
    value: [...new Set(under(e.path).map((f) => f.slice(e.path.length + 1).split('/')[0]!))].map((name) => ({
      name,
      kind: name.endsWith('.md') ? 'file' : 'dir',
    })),
  }) as never)
  on('process.run', (_$, e) => ({
    value: {
      exitCode: 0,
      stdout: e.argv[0] === 'git'
        ? `${host.branch}\n`
        : (e.argv[0] ?? '').endsWith('ck-view.sh')
          ? 'COUNTS: ready=1 in_progress=0 done=1\nRECOMMEND: /ck-code:build 02-03 — ready\nWHY: 1 ready'
          : (e.argv[0] ?? '').endsWith('statusline.sh') ? 'ck-code · ⚡ 02-03 Login form' : '',
      stderr: '', isStdoutTruncated: false, isStderrTruncated: false,
    },
  }))
  on('ui.open', (_$, e) => {
    host.opened.push(e)
    return { value: host.isPlaced ? { isPlaced: true } : { isPlaced: false, reason: 'none' } } as never
  })
  on('ui.toast', (_$, e) => {
    host.toasts.push(String((e as { text?: unknown }).text))
    return { value: undefined } as never
  })
  on('classic.UserPromptSubmit', () => ({}))
  return host
}
const say = async ($: Engine, prompt: string, session_title?: string) =>
  (await $.classic.UserPromptSubmit({ prompt, session_title } as never)).sessionTitle

test('a build names the chat after its story, several stories or its epic', async ($, on) => {
  project(on)
  expect(await say($, '/ck-code:build 02-03')).toBe('E02-S03 · Login form')
  expect(await say($, '/ck-code:build 02-03 02-04')).toBe('E02-S03 +1 · Login form')
  expect(await say($, '/ck-code:build --epic 2 --auto')).toBe('Epic 02 · Payments')
  expect(await say($, `/ck-code:build ${EPIC.slice(3)}/stories/04_logout.md --quick`)).toBe('E02-S04 · Logout')
  expect(await say($, '/ck-code:build 09-09')).toBeUndefined()
})

test('the other skills say what they are about', async ($, on) => {
  project(on)
  expect(await say($, '/ck-code:fix cart total is wrong')).toBe('Fix · Cart total is wrong')
  expect(await say($, '/ck-code:fix 02-03')).toBe('Fix · E02-S03 Login form')
  expect(await say($, '/ck-code:verify')).toBe('Verify · Billing')
  expect(await say($, '/ck-code:verify --epic 02')).toBe('Verify · Epic 02 Payments')
  expect(await say($, '/ck-code:plan docs/specs/2026-01-01_csv-export.md')).toBe('Plan · Csv export')
  expect(await say($, '/ck-code:ship')).toBeUndefined()
  expect(await say($, 'yes, go on')).toBeUndefined()
  expect(await say($, '/other:build 02-03')).toBeUndefined()
})

test('a bare build takes its name once its story has a branch, never the last branch', async ($, on) => {
  const host = project(on, { branch: 'story/02-04-logout' })
  expect(await say($, '/ck-code:build')).toBeUndefined()
  host.branch = 'story/02-03-login'
  expect(await say($, 'an agent finished')).toBe('E02-S03 · Login form')
  host.branch = 'story/02-04-logout'
  expect(await say($, 'thanks')).toBeUndefined()
})

test('a name the person typed stays in the terminal; the desktop app guards its own', async ($, on) => {
  const host = project(on)
  expect(await say($, '/ck-code:build 02-03', 'My release')).toBeUndefined()
  expect(await say($, '/ck-code:build 02-03', 'E02-S04 · Logout')).toBe('E02-S03 · Login form')
  expect(await say($, '/ck-code:build 02-03', 'E02-S03 · Login form')).toBeUndefined()
  host.entry = 'claude-desktop'
  expect(await say($, '/ck-code:build 02-03', 'Help with login')).toBe('E02-S03 · Login form')
})

test('a skill the model starts names the chat next time, but not over a test session', async ($, on) => {
  project(on)
  on('tool.call', () => ({ result: 'ok' }))
  await $.tool.call({ tool: 'Skill', skill: 'ck-code:build', args: '02-03' } as never)
  expect(await say($, 'ok', 'Verify · Billing')).toBeUndefined()
  await $.tool.call({ tool: 'Skill', skill: 'ck-code:build', args: '02-03' } as never)
  expect(await say($, 'ok')).toBe('E02-S03 · Login form')
})

test('chat_titles off names nothing', { options: { chat_titles: false } } as never, async ($: Engine, on: On) => {
  project(on)
  expect(await say($, '/ck-code:build 02-03')).toBeUndefined()
})

const typed = (command: string, args = '') =>
  ({ command, args, origin: { kind: 'composer' }, presentation: { isFullscreen: true, columns: 160 } }) as const

test('/ck-summary opens the story full size, and Close closes it', async ($, on) => {
  const host = project(on)
  const closed: string[] = []
  on('ui.close', (_$, e) => {
    closed.push(e.id)
    return { value: undefined } as never
  })
  await $.command.run(typed('ck-summary', '02-03'))
  expect(host.opened[0]).toMatchObject({ id: 'ck-summary', placement: 'full', closeOnEscape: true })
  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({
      plugin: 'ck-code', surface, component: 'Pane', requestId: 'ck-summary',
      props: { title: 'x', scroll: { offset: 0, bodyRows: 20 } } as never,
    })
    expect(await ui.find({ text: /Story 02-03 · Login form/ })).toBeDefined()
    await ui.press({ key: 'close' })
    await ui.unmount()
  }
  expect(closed).toEqual(['ck-summary', 'ck-summary'])
})

test('with no panel the summary is printed; a wrong id says so', async ($, on) => {
  project(on, { isPlaced: false })
  const out = await $.command.run(typed('ck-summary'))
  expect(out.text).toContain('# Story 02-03 · Login form')
  expect(out.text).toContain('## Acceptance criteria (1/2)')
  expect((await $.command.run(typed('ck-summary', '2'))).text).toContain('Epic 02 · Payments')
  expect((await $.command.run(typed('ck-summary', '07-01'))).text).toContain('No story 07-01')
  expect((await $.command.run(typed('ck-summary', 'login'))).text).toContain('Usage')
})

test("the band's Summary button opens the panel, at rest on both and mid-build on the desktop", async ($, on) => {
  const host = project(on)
  on('ui.render', () => ({ type: 'Text', props: {}, children: ['below'] }))
  await $.command.run(typed('ck-band'))
  await $.command.run(typed('ck-band'))
  const PROPS = { hasSurvey: false, isWorking: false, maxRows: 6, bodyColumns: 120, scroll: { offset: 0, bodyRows: 6 } }
  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ plugin: 'ck-code', surface, component: 'AbovePrompt', props: PROPS as never })
    await ui.press({ key: 'summary' })
    await ui.unmount()
  }
  expect(host.opened.length).toBe(2)
  const working = { ...PROPS, isWorking: true }
  const app = await $.ui.mount({ plugin: 'ck-code', surface: 'desktop', component: 'AbovePrompt', props: working as never })
  await app.press({ key: 'summary' })
  await app.unmount()
  expect(host.opened.length).toBe(3)
  const term = await $.ui.mount({ plugin: 'ck-code', surface: 'terminal', component: 'AbovePrompt', props: working as never })
  expect(await term.find({ key: 'summary' })).toBeUndefined()
  await term.unmount()
})

test('targets: dates in a path are no ids, branches name their story or epic', () => {
  expect(targetOf('_ck-code/tasks/2026-01-01_x')).toBeUndefined()
  expect(targetOf('02-03 02-03 02-05')).toEqual({ kind: 'story', ids: ['02-03', '02-05'] })
  expect(branchTarget('fix/02-03-x')).toEqual({ kind: 'story', ids: ['02-03'] })
  expect(branchTarget('epic/02-pay')).toEqual({ kind: 'epic', epic: '02' })
  expect(branchTarget('main')).toBeUndefined()
})

test('text: commands, details and titles', () => {
  expect(parseCommand('/ck-code:build', 'ck-code')).toEqual({ skill: 'build', args: '' })
  expect(parseCommand('run /ck-code:build', 'ck-code')).toBeUndefined()
  expect(detail('--quick add a very long description that goes on and on for ever')).toBe('Add a very long description that goes on and on…')
  expect(detail('replicate https://example.com/a?b=c')).toBe('Replicate example.com')
  for (const t of ['E02-S03 · x', 'E02-S03 +1 · x', 'Epic 02 · x', 'T-05 · x', 'Fix · x']) expect(isOurTitle(t)).toBe(true)
  for (const t of ['My release', 'Fix the cart', 'Plan for May']) expect(isOurTitle(t)).toBe(false)
})

test('summaries: a bug comes first with its newest report, an epic lists its stories', () => {
  const bug = story('02-03', 'Login form', 'bug', '\n## Bug Report: 2026-01-01\n\nold\n\n## Bug Report: 2026-02-02\n\nnew one\n\n### Fix Plan\n- smallest change\n')
  const { markdown } = storySummary(bug)
  expect(markdown).toContain('## Bug to fix\n\nnew one')
  expect(markdown).toContain('smallest change')
  expect(markdown).not.toContain('old')
  expect(markdown).not.toContain('Private detail')
  expect(storySummary(story('02-03', 'x')).markdown).not.toContain('Bug')
  expect(section('## A\n\none\n\n### B\n\ntwo\n\n## C', 'A')).toBe('one\n\n### B\n\ntwo')
  const epic = epicSummary(FILES[`${EPIC}/EPIC.md`]!, [story('02-03', 'Login form'), story('02-04', 'Logout', 'done'), story('02-05', 'Old', 'skip')])
  expect(epic.title).toBe('Epic 02 · Payments')
  expect(epic.markdown).toContain('## Stories (1/2 done)')
  expect(epic.markdown).toContain('- ✓ **02-04** Logout · done')
})
