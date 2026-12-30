// install：分层安装，默认 dry-run。每层先算 pending，0 就 noop。
import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'
import { loadProfile } from '../host/profile.mjs'
import { processRunning } from '../probe/alive.mjs'
import { ensureFreePort } from '../util/net.mjs'
import * as baseline from '../layers/baseline.mjs'
import * as rules from '../layers/rules.mjs'
import * as agent from '../layers/agent.mjs'
import * as hooks from '../layers/hooks.mjs'
import * as ide from '../layers/ide.mjs'
import * as binary from '../layers/binary.mjs'
import * as update from '../layers/update.mjs'
import * as cli from '../layers/cli.mjs'
import * as plugin from '../layers/plugin.mjs'
import * as envroute from '../layers/envroute.mjs'
import * as memembed from '../layers/memembed.mjs'
import { signAppBundle } from '../util/platform.mjs'
import { readStamp, writeStamp } from '../state/stamp.mjs'
import { ownDivertOn } from './divert.mjs'
import { probeAlive } from '../probe/alive.mjs'

export const LAYERS = { baseline, rules, agent, hooks, plugin, envroute, ide, binary, cli, update }

export function parseLayers(opts, flags = {}) {
  if (flags['zero-patch']) return ['baseline', 'rules', 'hooks', 'plugin', 'envroute']
  if (flags.native) return ['baseline', 'rules', 'agent', 'hooks']
  if (flags.lite) return ['baseline', 'rules', 'hooks']
  if (!opts.layer) return ['baseline', 'rules', 'hooks', 'ide', 'binary', 'cli', 'update']
  const want = String(opts.layer).split(',').map((s) => s.trim()).filter(Boolean)
  for (const w of want) if (!LAYERS[w]) throw new Error('Tầng không hợp lệ: ' + w + ' (hỗ trợ: ' + Object.keys(LAYERS).join('/') + ')')
  return want
}

export function run(cfg, { flags, opts }) {
  const layers = parseLayers(opts, flags)
  const workspaces = opts.workspaces ? String(opts.workspaces).split(',').filter(Boolean) : []
  const needsHostProfile = layers.some((l) => ['ide', 'binary', 'cli'].includes(l))
  const prof = needsHostProfile
    ? loadProfile(cfg, null, { autoAdapt: Boolean(flags.apply), saveAdapted: Boolean(flags.apply) })
    : { ok: false, version: null, profile: null }
  if (prof.adaptedFrom) log.ok(`profile: đã tự tái neo thích ứng ${prof.version} (từ ${prof.adaptedFrom}, độ phủ ${(prof.coverage * 100).toFixed(1)}%)`)
  let pending = 0
  let worst = EXIT.OK
  const rows = []

  // 写 asar 改道之前必须先确认 divert 端口可用：
  // 端口被第三方占用时，asar 一改就吊死（代理起不来 = 掉登录）。
  // 被占就顺延到空闲端口并写回配置，asar 与代理用同一个新端口。
  if (layers.includes('ide') || layers.includes('envroute')) {
    return ensurePortThenInstall(cfg, { flags, opts, layers, workspaces, prof, pending, worst, rows })
  }
  return installLayers(cfg, { flags, layers, workspaces, prof, pending, worst, rows })
}

/**
 * 为 ide 改道选定 divert 端口：
 *  - 本目录代理在跑 → 沿用
 *  - 端口上是旧版本/旧解压目录的 agarmor 代理（/__agarmor_alive 返回 200）→ 保留原端口，
 *    交由后续 divert start 原地接管替换，避免每次升级解压新目录都顺延 50100→50101→50102 堆僵尸进程
 *  - 被其它第三方软件占用 → 顺延到空闲端口并写回配置
 */
export async function resolveInstallPort(cfg, { apply = false } = {}) {
  const own = await ownDivertOn(cfg)
  if (own.ours) return { free: true, port: own.port, changed: false, why: 'own-running' }
  const want = Number(cfg.divert?.port || 50100)
  const alive = await probeAlive(want, { timeoutMs: 1200 })
  if (alive.ok) {
    return { free: true, port: want, changed: false, why: 'foreign-agarmor-takeover' }
  }
  return ensureFreePort(cfg, { apply })
}

async function ensurePortThenInstall(cfg, ctx) {
  const { flags } = ctx
  const r = await resolveInstallPort(cfg, { apply: Boolean(flags.apply) })
  if (r.why === 'own-running') {
    log.info('divert: proxy của thư mục này đang chạy, tiếp tục dùng cổng ' + r.port)
    return installLayers(cfg, ctx)
  }
  if (r.why === 'foreign-agarmor-takeover') {
    log.info('divert: cổng ' + r.port + ' đang có bản proxy cũ -> giữ nguyên cổng để divert start tiếp quản tại chỗ')
    return installLayers(cfg, ctx)
  }
  if (!r.free) {
    log.error('divert: không tìm thấy cổng trống (' + (r.error || 'no-free-port') + ') — hãy đóng ứng dụng đang chiếm cổng trước (từ chối ghi đè app.asar để tránh lỗi đăng nhập)')
    if (flags.json) console.log(JSON.stringify({ applied: false, pending: 1, error: r.error || 'no-free-port', rows: ctx.rows }, null, 2))
    return EXIT.ACTION
  }
  if (r.changed) {
    // Cổng mới phải có hiệu lực ngay cho các tầng tiếp theo
    cfg.divert = { ...(cfg.divert || {}), port: r.port }
    log.warn(`divert: cổng ${r.previous} đang bị chiếm -> chuyển sang ${r.port}${flags.apply ? ' (đã ghi lại cấu hình)' : ' (dry-run chưa ghi)'}`)
  } else {
    log.info('divert: cổng ' + r.port + ' khả dụng')
  }
  return installLayers(cfg, ctx)
}

function installLayers(cfg, { flags, layers, workspaces, prof, pending, worst, rows }) {
  let bundleChanged = false
  for (const name of layers) {
    const mod = LAYERS[name]
    const st = (name === 'ide' || name === 'binary')
      ? mod.status(cfg, prof.ok ? prof.profile : null)
      : mod.status(cfg, { workspaces })
    rows.push({ layer: name, pending: st.pending, notes: st.notes })
    pending += st.pending
    if (st.pending === 0) { log.info(`${name}: aligned (noop)`); continue }

    // 写 exe/asar 期间应用得关掉；--force 可越过（exe 仍可能被占，会走 locked 分支）
    const needsClosed = name === 'ide' || name === 'binary'
    if (needsClosed && processRunning('Antigravity.exe').running && !flags.force) {
      log.warn(`${name}: Antigravity đang chạy -> deferred (--force để bỏ qua)`)
      rows[rows.length - 1].deferred = true
      worst = Math.max(worst, EXIT.ACTION)
      continue
    }

    const r = name === 'update'
      ? mod.freeze(cfg, { apply: flags.apply, withHosts: Boolean(flags['with-hosts']) })
      : mod.install(cfg, {
        apply: flags.apply, workspaces,
        profile: prof.ok ? prof.profile : null,
        force: Boolean(flags.force),
        forceForeign: Boolean(flags['force-foreign']),
      })
    if (r?.reason) {
      rows[rows.length - 1].blocked = r.reason
      if (!['planned'].includes(r.reason)) worst = Math.max(worst, EXIT.ACTION)
    }
    // ide / binary / update 三层写的是 .app bundle 里的文件；macOS 上改完必须重签
    if (flags.apply && ['ide', 'binary', 'update'].includes(name) && (r?.changed || r?.ok)) bundleChanged = true
  }

  if (flags.apply && bundleChanged) {
    const s = signAppBundle(cfg)
    if (s.ok) log.ok('sign: đã ký lại ad-hoc ' + s.bundle)
    else if (!s.skipped) { log.error('sign: ký lại thất bại (ứng dụng sẽ không mở được): ' + s.err); worst = Math.max(worst, EXIT.ACTION) }
  }

  if (flags.apply && worst === EXIT.OK) {
    const prevLayers = readStamp(cfg)?.layers || {}
    const nextLayers = { ...prevLayers }
    for (const name of layers) {
      if (!nextLayers[name]) nextLayers[name] = { aligned: true, version: prof.version || null }
    }
    writeStamp(cfg, { version: prof.version || null, layers: nextLayers })
  }

  if (flags.apply && flags['zero-patch'] && cfg.memembed?.enabled !== false) {
    try {
      const mr = memembed.apply(cfg)
      if (mr.supported && mr.procs?.length) {
        const okCount = mr.procs.filter((p) => p.ok).length
        const denied = mr.procs.some((p) => String(p.error || '').includes('open-failed:5'))
        log.ok(`memembed: đã nạp mẫu bộ nhớ cho ${okCount}/${mr.procs.length} tiến trình language_server đang chạy`)
        if (denied) log.warn('memembed: một số tiến trình thiếu quyền (ERROR_ACCESS_DENIED), hãy chạy lại với quyền quản trị hoặc khởi động lại Antigravity ở quyền thường')
      }
    } catch {}
  }

  if (flags.json) { console.log(JSON.stringify({ applied: Boolean(flags.apply), pending, rows }, null, 2)); return pending && !flags.apply ? EXIT.ACTION : worst }
  if (!pending) { log.ok('Tất cả đã đồng bộ'); return worst }
  if (!flags.apply) { log.warn(`Còn ${pending} mục chờ xử lý — thêm --apply để ghi đĩa`); return EXIT.ACTION }
  log.ok('Đã ghi đĩa; hãy chạy verify để kiểm tra lại')
  return worst
}
