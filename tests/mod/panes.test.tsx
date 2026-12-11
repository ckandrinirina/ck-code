import { expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'
import type { On } from 'claude-code'

function project(on: On) {
  mock.clock(on)
  mock.store(on)
  on('session.cwd', () => ({ value: '/p' }))
  on('fs.exists', (_$, e) => ({ value: e.path === '/p/_ck-code/docs/architecture' }))
  on('fs.list', () => ({ value: [] }))
  on('process.run', (_$, e) => ({
    value: {
      exitCode: 0,
      stdout: (e.argv[0] ?? '').endsWith('ck-view.sh')
        ? 'COUNTS: ready=4 in_progress=0 done=2\nRECOMMEND: /ck-code:build 01-02 — ready\nWHY: 4 ready'
        : '',
      stderr: '', isStdoutTruncated: false, isStderrTruncated: false,
    },
  }))
}
const typed = (command: string) =>
  ({ command, args: '', origin: { kind: 'composer' }, presentation: { isFullscreen: true, columns: 160 } }) as const
const PROPS = { hasSurvey: false, isWorking: false, maxRows: 6, bodyColumns: 120, scroll: { offset: 0, bodyRows: 6 } }

// /ck-band twice: hidden, then shown and refreshed.
async function loadBand($: Engine) {
  await $.command.run(typed('ck-band'))
  await $.command.run(typed('ck-band'))
}

test('a row of the agents pane opens that agent', async ($, on) => {
  project(on)
  const viewed: unknown[] = []
  on('agent.list', () => ({
    value: [{ id: 'a1', type: 'ck-code:story-implementer', status: 'running', description: 'Implement 02-01', kind: 'local_agent', taskStatus: 'running', label: 'x', startTime: 0 }],
  }) as never)
  on('ui.status', () => ({ value: undefined }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('ui.view', (_$, e) => {
    viewed.push(e.agentId)
    return { value: {} } as never
  })
  await $.command.run(typed('ck-agents'))
  const ui = await $.ui.mount({
    plugin: 'ck-code', surface: 'terminal', component: 'Pane', requestId: 'ck-agents',
    props: { title: 'x', scroll: { offset: 0, bodyRows: 20 } } as never,
  })
  expect(await ui.find({ text: /Implement 02-01/ })).toBeDefined()
  await ui.press({ key: 'a1' })
  expect(viewed).toEqual(['a1'])
  await ui.unmount()
})

test('Run on the band runs the next command, arguments apart', async ($, on) => {
  project(on)
  on('ui.render', () => ({ type: 'Text', props: {}, children: ['below'] }))
  const ran: string[] = []
  on('command.run', (_$, e) => {
    ran.push(`${e.command}|${e.args}`)
    return { text: '' }
  })
  await loadBand($)
  const ui = await $.ui.mount({ plugin: 'ck-code', surface: 'terminal', component: 'AbovePrompt', props: PROPS as never })
  await ui.press({ key: 'run' })
  expect(ran).toContain('ck-code:build|01-02')
  await ui.unmount()
})

test('the empty prompt names the next command; a push prompt says what it does', async ($, on) => {
  project(on)
  let text: unknown
  on('ui.render', () => ({ type: 'Text', props: {}, children: ['the engine'] }))
  // A hook that names no component never hears this one.
  on('ui.render', { component: 'Placeholder' }, (_$, e, next) => {
    text = e.props.text
    return next(e)
  })
  await loadBand($)
  const hint = await $.ui.mount({ plugin: 'ck-code', surface: 'terminal', component: 'Placeholder', props: { text: null, sessionId: 's', file: null } } as never)
  expect(text).toBe('/ck-code:build 01-02')
  await hint.unmount()
  const ask = (command: string) =>
    $.ui.mount({ plugin: 'ck-code', surface: 'terminal', component: 'Ask', props: { tool: 'Bash', input: { command }, tool_use_id: 'x' } } as never)
  const push = await ask('git push origin story/01-02')
  expect(await push.find({ text: /merges nothing/ })).toBeDefined()
  expect(await push.find({ type: 'engine' })).toBeDefined()
  await push.unmount()
  const other = await ask('npm install')
  expect(await other.find({ text: /◆ ck-code/ })).toBeUndefined()
  await other.unmount()
})
