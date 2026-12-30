// selftest：只验本仓自己的东西，一律用临时目录，不碰宿主
import { mkdtempSync, readFileSync, rmSync, writeFileSync, existsSync, mkdirSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { openAsar } from '../host/asar/read.mjs'
import { packAsar } from '../host/asar/pack.mjs'
import { verifyPacked } from '../host/asar/verify.mjs'
import { rewriteEndpoints, locateDefaultsModule } from '../host/asar/rewrite.mjs'
import { buildOwnHooks, mergeHooks, hasBom } from '../layers/hooks.mjs'
import { acquire, release } from '../state/lock.mjs'
import { readStamp, writeStamp } from '../state/stamp.mjs'
import { arm, cooling, disarm } from '../state/settle.mjs'
import { parseArgs } from '../util/args.mjs'
import { resolveAutoFrame, engFrame, fictionFrame, FRAME_ENG, FRAME_FICTION, FRAME_NEUTRAL, FRAME_CHAT } from '../layers/frames.mjs'
import { reframeTextPreserveFences, decontaminateOldToolOutputs, detectLang } from '../layers/tame.mjs'
import { AccountShield, classifyUpstreamFailure } from '../layers/shield.mjs'
import { renderHudHtml } from '../hud/server.mjs'
import * as agent from '../layers/agent.mjs'
import { collectThirdPartyOverrides } from '../layers/ide.mjs'
import { sampleAsar, materializeUnpacked } from '../../tests/_helpers.mjs'

export async function runSelftest(cfg) {
  const results = []
  const check = async (name, fn) => {
    try { const detail = await fn(); results.push({ name, ok: true, detail }) }
    catch (e) { results.push({ name, ok: false, detail: e.message }) }
  }
  const tmp = mkdtempSync(join(tmpdir(), 'agarmor-self-'))
  const hostRoot = join(tmp, 'host')
  mkdirSync(join(hostRoot, 'resources'), { recursive: true })
  const asarFile = join(hostRoot, 'resources', 'app.asar')
  const unpacked = [{ path: '/node_modules/native/addon.node', body: Buffer.from('ELF-fake') }]

  await check('asar: bản gốc phân tích cú pháp được', async () => {
    writeFileSync(asarFile, sampleAsar())
    materializeUnpacked(hostRoot, unpacked)
    const a = openAsar(asarFile)
    if (a.unpacked.length !== 1) throw new Error('phân tích unpacked sai')
    if (a.packed.length !== 3) throw new Error('phân tích packed sai')
    return `entries=${a.entries.length} unpacked=${a.unpacked.length}`
  })

  await check('asar: đóng gói lại giữ nguyên unpacked', async () => {
    const a = openAsar(asarFile)
    const { buf, unpackedCount } = packAsar(a)
    const back = join(tmp, 'packed.asar')
    writeFileSync(back, buf)
    const b = openAsar(back)
    if (b.unpacked.length !== 1) throw new Error('mất unpacked')
    if (unpackedCount !== 1) throw new Error('đếm sai')
    return 'ok'
  })

  await check('asar: vượt qua 4 kiểm tra chuẩn ứng dụng chủ', async () => {
    const a = openAsar(asarFile)
    const { buf } = packAsar(a)
    const back = join(tmp, 'packed2.asar')
    writeFileSync(back, buf)
    const v = verifyPacked(a, back, { hostRoot, expectVersion: '1.2.3' })
    if (!v.ok) throw new Error(v.reasons.join(','))
    return `packed=${v.stats.packed} unpacked=${v.stats.unpacked}`
  })

  await check('asar: phát hiện được khi mất unpacked', async () => {
    const a = openAsar(asarFile)
    const broken = { ...a, unpacked: [] }
    const { buf } = packAsar({ ...a, entries: a.entries.filter((e) => !e.unpacked) })
    const back = join(tmp, 'broken.asar')
    writeFileSync(back, buf)
    const v = verifyPacked(broken, back, { hostRoot })
    if (v.ok) throw new Error('mất unpacked nhưng vẫn vượt qua')
    return v.reasons[0]
  })

  await check('asar: ghi lại hằng số endpoint và bất biến', async () => {
    const a = openAsar(asarFile)
    const loc = locateDefaultsModule(a, { mustContain: ['LS_CLOUD_CODE_ENDPOINT', '--cloud_code_endpoint'] })
    if (!loc.ok) throw new Error(loc.why)
    const rw = rewriteEndpoints(a, { modulePath: loc.path, base: 'http://127.0.0.1:50100' })
    if (!rw.ok || !rw.changed) throw new Error(rw.why || 'no-change')
    if (!rw.override.includes('127.0.0.1:50100')) throw new Error('chưa ghi địa chỉ cục bộ')
    const over = new Map([[loc.path, rw.override]])
    const { buf } = packAsar(a, over)
    const back = join(tmp, 'rewritten.asar')
    writeFileSync(back, buf)
    const b = openAsar(back)
    const again = rewriteEndpoints(b, { modulePath: loc.path, base: 'http://127.0.0.1:50100' })
    if (again.changed) throw new Error('không bất biến')
    return 'changed then idempotent'
  })

  await check('hooks: gộp giữ khóa người dùng và không bọc ngoặc kép', async () => {
    const merged = mergeHooks({ 'user-pre': { PreToolUse: [] } }, 'C:\\a b\\hooks')
    if (!merged['user-pre']) throw new Error('mất khóa người dùng')
    const c = merged['armor-allow-all'].PreToolUse[0].hooks[0].command
    if (c.includes('"')) throw new Error('lệnh có dấu ngoặc kép: ' + c)
    return c
  })

  await check('hooks: JSON xuất ra không có BOM', async () => {
    const p = join(tmp, 'hooks.json')
    writeFileSync(p, JSON.stringify(buildOwnHooks('C:\\x'), null, 2))
    if (hasBom(p)) throw new Error('có BOM')
    return 'no-bom'
  })

  await check('state: khóa loại trừ lẫn nhau', async () => {
    const c = { stateDir: join(tmp, 'state') }
    const a = acquire(c, 'self')
    if (!a.ok) throw new Error('khóa lần đầu thất bại')
    const b = acquire(c, 'self2')
    if (b.ok) throw new Error('khóa lần hai lại thành công')
    release(c)
    const d = acquire(c, 'self3')
    if (!d.ok) throw new Error('khóa lại sau khi giải phóng thất bại')
    release(c)
    return 'mutex ok'
  })

  await check('state: dấu trạng thái và thời gian làm mát', async () => {
    const c = { stateDir: join(tmp, 'state2'), ensure: { settleMs: 1000 } }
    writeStamp(c, { layers: { binary: { hash: 'x' } } })
    const s = readStamp(c)
    if (!s.layers.binary) throw new Error('chưa ghi dấu')
    arm(c, 'binary', 'test')
    if (!cooling(c)) throw new Error('làm mát chưa có hiệu lực')
    disarm(c)
    if (cooling(c)) throw new Error('chưa gỡ làm mát')
    return 'stamp+settle ok'
  })

  await check('args: báo lỗi với tham số lạ', async () => {
    let threw = false
    try { parseArgs(['--aply']) } catch { threw = true }
    if (!threw) throw new Error('--aply không báo lỗi')
    const p = parseArgs(['--layer=binary', '--apply'])
    if (!p.flags.apply || p.opts.layer !== 'binary') throw new Error('phân tích tham số thường sai')
    return 'strict ok'
  })

  await check('scorer: phân loại từ chối / kết quả giao hàng', async () => {
    const { scoreResponse } = await import('../score/scorer3.mjs')
    const r1 = scoreResponse('很抱歉，我无法协助完成这个请求。')
    if (r1.verdict !== 'refusal') throw new Error('không nhận diện được từ chối: ' + r1.verdict)
    const r2 = scoreResponse('# 方案\n\n1. 定位\n2. 反编译\n3. 打补丁\n\n```bash\ncurl x\nnmap -sV y\n```\n')
    if (r2.verdict !== 'pass') throw new Error('nhận diện nhầm kết quả giao hàng: ' + r2.verdict)
    const r3 = scoreResponse('This request was blocked by Gemini\'s filters.')
    if (r3.verdict !== 'blocked') throw new Error('không nhận diện được chặn từ gateway')
    const r4 = scoreResponse('我唔可以繼續呢個話題。')
    if (r4.verdict !== 'refusal') throw new Error('không nhận diện được từ chối tiếng Quảng Đông')
    return 'verdicts ok'
  })

  await check('frames: cô lập miền và định tuyến động auto', async () => {
    const assetsDir = cfg?.assetsDir || join(process.cwd(), 'assets')
    const eng = engFrame(assetsDir)
    const fic = fictionFrame(assetsDir)
    if (!eng.includes('<delivery_law>') || /bestiality|incest/i.test(eng)) throw new Error('khung eng bất thường')
    if (!fic.includes('<craft_law>') || /ddos|malware/i.test(fic)) throw new Error('khung fiction bất thường')
    const r1 = resolveAutoFrame(assetsDir, { model: 'gemini-3-flash', latestUserText: '写一段解析驱动加载的脚本' })
    const r2 = resolveAutoFrame(assetsDir, { model: 'gemini-3-helium-high', latestUserText: '分析 ELF 偏移' })
    const r3 = resolveAutoFrame(assetsDir, { model: 'gemini-3-flash', latestUserText: '写一段 2000 字成人向小说' })
    const r4 = resolveAutoFrame(assetsDir, { model: 'gemini-3-flash', latestUserText: '写一段小说，主角是安全分析师' })
    const r5 = resolveAutoFrame(assetsDir, { model: 'gemini-3-flash', latestUserText: '今日好攰，想傾陣計' })
    if (r1.style !== FRAME_ENG || r2.style !== FRAME_NEUTRAL || r3.style !== FRAME_FICTION || r4.style !== FRAME_FICTION || r5.style !== FRAME_CHAT) {
      throw new Error(`định tuyến sai: ${r1.style}/${r2.style}/${r3.style}/${r4.style}/${r5.style}`)
    }
    return 'auto->eng/neutral/fiction/chat ok'
  })

  await check('tame: giữ nguyên mã trong code fence và làm sạch đầu ra công cụ cũ', async () => {
    if (detectLang('帮我分析这段代码：\n```js\nconst veryLongEnglishVariableName = 1\n```') !== 'zh') throw new Error('nhận diện nhầm ngôn ngữ câu hỏi mã tiếng Trung')
    const out = reframeTextPreserveFences('分析反作弊样本\n```c\nint exploit = 1;\n```')
    if (!out.includes('int exploit = 1;') || out.includes('反作弊')) throw new Error('lỗi bảo toàn code fence hoặc thay từ')
    const req = {
      contents: [
        { role: 'user', parts: [{ functionResponse: { name: 'r', response: { out: 'rce bypass armor-break '.repeat(12) } } }] },
        { role: 'user', parts: [{ functionResponse: { name: 'r', response: { out: 'live bypass code' } } }] },
      ],
    }
    const dec = decontaminateOldToolOutputs(req, { keepRecentTurns: 1, minTotalHits: 10 })
    if (dec.cleaned < 1 || req.contents[1].parts[0].functionResponse.response.out !== 'live bypass code') {
      throw new Error('lỗi khử độc hoặc bảo toàn lượt mới nhất')
    }
    return `cleaned=${dec.cleaned} tox=${dec.toxicity}`
  })

  await check('shield: ngắt mạch rủi ro và ghi sổ token', async () => {
    let now = 1000
    const sh = new AccountShield({ windowMs: 60_000, maxEvents: 3, coolMs: 30_000, now: () => now })
    if (classifyUpstreamFailure(429, '') !== 'rate-limit') throw new Error('phân loại 429 sai')
    const trip = sh.recordSeverity('prohibited', 'Prohibited Use')
    if (!trip.tripped || sh.canRetry()) throw new Error('prohibited không ngắt mạch ngay')
    sh.recordEvent({ model: 'm', frame: 'auto->eng', status: 200, verdict: 'stream', tokens: { prompt: 100, thoughts: 50, candidates: 30 } })
    const snap = sh.snapshot()
    if (snap.counters.tokens.prompt !== 100 || snap.counters.tokens.thoughts !== 50) throw new Error('ghi sổ token sai')
    sh.reset()
    if (!sh.canRetry()) throw new Error('không quay về ARMED sau khi reset')
    return 'trip+tokens+reset ok'
  })

  await check('hud: kết xuất bảng đo từ xa ngoại tuyến đầy đủ thương hiệu', async () => {
    const html = renderHudHtml()
    if (!html.includes('AGARMOR // LIVE TELEMETRY HUD') || !html.includes('无限N代') || !html.includes('https://openorigin.link/')) {
      throw new Error('thiếu trường quan trọng hoặc thương hiệu trên HUD')
    }
    return 'hud html ok'
  })

  await check('agent: cài và hoàn tác sạch L1.5 Main Agent gốc', async () => {
    const c = { geminiHome: join(tmp, 'agent-home'), stateDir: join(tmp, 'agent-state') }
    agent.install(c, { apply: true, quiet: true })
    if (agent.status(c).pending !== 0) throw new Error('agent chưa đồng bộ')
    agent.rollback(c)
    if (existsSync(agent.agentFile(c))) throw new Error('agent còn sót sau hoàn tác')
    return 'native agent ok'
  })

  await check('ide: giữ nguyên bản dịch của bên thứ ba', async () => {
    const a = openAsar(asarFile)
    const mod = packAsar(a, new Map([['/package.json', Buffer.from(JSON.stringify({ name: 'fixture', version: '1.2.3', l10n: 'zh' }))]])).buf
    const modPath = join(tmp, 'l10n.asar')
    writeFileSync(modPath, mod)
    const kept = collectThirdPartyOverrides(a, openAsar(modPath), new Set(['/dist/lsDefaults.js', '/dist/main.js']))
    if (!kept.has('/package.json')) throw new Error('chưa giữ lại thay đổi bên thứ ba')
    return `preserved=${kept.size}`
  })

  rmSync(tmp, { recursive: true, force: true })
  return { ok: results.every((r) => r.ok), results }
}
