// uninstall：固定顺序逆放 —— binary → asar → rules → hooks → baseline → 停代理 → 清戳
import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'
import { existsSync, rmSync } from 'node:fs'
import { join } from 'node:path'
import { homedir } from 'node:os'
import { execFileSync } from 'node:child_process'
import { clearStamp, readStamp } from '../state/stamp.mjs'
import { loadProfile } from '../host/profile.mjs'
import { isRunning, launchApp } from '../util/launch.mjs'
import * as baseline from '../layers/baseline.mjs'
import * as rules from '../layers/rules.mjs'
import * as agent from '../layers/agent.mjs'
import * as hooks from '../layers/hooks.mjs'
import * as ide from '../layers/ide.mjs'
import * as binary from '../layers/binary.mjs'
import * as cli from '../layers/cli.mjs'
import * as plugin from '../layers/plugin.mjs'
import * as envroute from '../layers/envroute.mjs'
import * as memembed from '../layers/memembed.mjs'
import * as update from '../layers/update.mjs'
import { stopDivert } from './divert.mjs'
import { signAppBundle } from '../util/platform.mjs'

/** 清理各平台开机自启项（直接跑 `agarmor uninstall --apply` 时 wrapper 不会代劳）。
 *  io 注入只用于测试；生产调用走当前平台默认路径。 */
export function removeAutostart(cfg = {}, io = {}) {
  const platform = io.platform || process.platform
  const home = io.home || homedir()
  const appData = io.appData || process.env.APPDATA || join(home, 'AppData', 'Roaming')
  const configHome = io.configHome || process.env.XDG_CONFIG_HOME || join(home, '.config')
  const exec = io.exec || ((cmd, args) => { execFileSync(cmd, args, { stdio: 'ignore', windowsHide: true, timeout: 15000 }) })
  const removed = []
  const rmFile = (p) => { if (existsSync(p)) { try { rmSync(p, { force: true }); removed.push(p) } catch {} } }
  const tryExec = (cmd, args) => { try { exec(cmd, args) } catch {} }
  if (platform === 'darwin') {
    const label = 'com.agarmor.divert'
    const uid = io.uid ?? (typeof process.getuid === 'function' ? process.getuid() : null)
    if (uid !== null && uid !== undefined) tryExec('launchctl', ['bootout', `gui/${uid}/${label}`])
    rmFile(join(home, 'Library', 'LaunchAgents', label + '.plist'))
  } else if (platform === 'linux') {
    tryExec('systemctl', ['--user', 'disable', '--now', 'agarmor-divert.service'])
    rmFile(join(configHome, 'systemd', 'user', 'agarmor-divert.service'))
  } else if (platform === 'win32') {
    const startup = join(appData, 'Microsoft', 'Windows', 'Start Menu', 'Programs', 'Startup')
    rmFile(join(startup, 'agarmor-divert.lnk'))
    rmFile(join(startup, '无限N代-反重力-代理.lnk'))
    tryExec('reg', ['delete', 'HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run', '/v', 'AgArmorDivert', '/f'])
  }
  return { removed, platform }
}

export async function run(cfg, { flags }) {
  const prof = await loadProfile(cfg)
  const plan = ['binary', 'agy-cli', 'asar', 'update', 'rules', 'agent', 'hooks', 'baseline', 'dừng proxy', 'xóa dấu']
  log.info('Thứ tự gỡ bỏ: ' + plan.join(' → '))
  if (!flags.apply) { log.warn('dry-run; thêm --apply để thực thi'); return EXIT.ACTION }

  const appRunning = isRunning()
  if (appRunning) {
    log.warn('Ứng dụng đang chạy: tầng binary có thể bị khóa, lỗi sẽ được báo rõ thay vì im lặng')
  }

  const runStep = (name, fn) => {
    try { return fn() }
    catch (e) { log.warn(`${name}: ngoại lệ khi khôi phục (${e?.message || e}), tiếp tục các tầng sau`); return { restored: false, ok: false, reason: 'error:' + (e?.code || e?.message || e), targets: [], env: [] } }
  }

  const failures = []
  const fail = (name, why) => { if (why) failures.push(name + ': ' + why) }
  const before = (fn) => { try { return fn() } catch { return null } }
  const bArmored = before(() => ['armored', 'armored-residual'].includes(binary.status(cfg, prof.ok ? prof.profile : null).shape))
  const aLocal = before(() => Boolean(ide.status(cfg, prof.ok ? prof.profile : null).local)) === true
  const uFrozen = before(() => update.status(cfg).frozen === true) === true
  const rOurs = before(() => Boolean(rules.audit(cfg).ours)) === true
  const blApplied = before(() => baseline.status(cfg).pending === 0) === true

  const b = runStep('binary', () => binary.rollback(cfg, prof.ok ? prof.profile : null))
  log[b.restored ? 'ok' : 'warn']('binary: ' + (b.restored ? 'đã khôi phục' : b.reason))
  if (!b.restored && (bArmored || String(b.reason || '').startsWith('error:'))) fail('binary', b.reason)

  const c = runStep('agy-cli', () => cli.rollback(cfg, prof.ok ? prof.profile : null))
  const cFailed = (c.targets || []).filter((x) => x && x.restored === false && x.reason && x.reason !== 'not-armored')
  log.ok('agy-cli: khôi phục ' + (c.targets || []).filter((x) => x.restored).length + ' tệp nhị phân, dọn env ' + (c.env || []).length + ' tệp rc')
  for (const x of cFailed) fail('agy-cli', x.file + ' ' + x.reason)

  const a = runStep('asar', () => ide.rollback(cfg))
  log[a.restored ? 'ok' : 'warn']('asar: ' + (a.restored ? 'đã khôi phục' : a.reason))
  if (!a.restored && (aLocal || String(a.reason || '').startsWith('error:'))) fail('asar', a.reason)

  const u = cfg.hostRoot ? runStep('update', () => update.unfreeze(cfg, { apply: true })) : { ok: false, reason: 'host-missing' }
  log[u.ok ? 'ok' : 'warn']('update: ' + (u.ok ? 'đã mở khóa' : u.reason))
  if (!u.ok && uFrozen) fail('update', u.reason)

  const r = runStep('rules', () => rules.rollback(cfg))
  log[r.restored ? 'ok' : 'warn']('rules: ' + (r.restored ? 'đã khôi phục' : r.reason))
  if (!r.restored && rOurs && !['nothing', 'no-backup, removed'].includes(r.reason)) fail('rules', r.reason)

  const ag = runStep('agent', () => agent.rollback(cfg))
  if (ag.restored || ag.reason === 'no-backup, removed') log.ok('agent: ' + (ag.restored ? 'đã khôi phục' : 'đã dọn dẹp'))
  if (ag && !ag.restored && String(ag.reason || '').startsWith('error:')) fail('agent', ag.reason)

  const pl = runStep('plugin', () => plugin.rollback(cfg))
  if (pl?.removed) log.ok('plugin: đã gỡ plugin thanh bên')

  const er = runStep('envroute', () => envroute.rollback(cfg))
  if (er?.removed) log.ok('envroute: đã xóa biến môi trường CLOUD_CODE_URL')

  try {
    const mr = memembed.restore(cfg)
    if (mr.supported && mr.procs?.length) log.ok(`memembed: đã khôi phục mẫu bộ nhớ cho ${mr.procs.length} tiến trình đang chạy`)
  } catch {}

  const h = runStep('hooks', () => hooks.rollback(cfg))
  log.ok('hooks: đã xử lý ' + (Array.isArray(h) ? h.length : 0) + ' mục tiêu')

  const bl = runStep('baseline', () => baseline.rollback(cfg))
  log[bl.restored ? 'ok' : 'warn']('baseline: ' + (bl.restored ? 'đã khôi phục' : bl.reason))
  if (!bl.restored && (blApplied || String(bl.reason || '').startsWith('error:'))) fail('baseline', bl.reason)

  await stopDivert(cfg)
  log.ok('divert: đã dừng')
  const auto = removeAutostart(cfg)
  if (auto.removed.length) log.ok('self-start: đã gỡ ' + auto.removed.length + ' mục tự khởi động')

  // macOS: khôi phục tệp trong bundle không tự khôi phục chữ ký, cần ký lại ad-hoc
  const s = signAppBundle(cfg)
  if (s.ok) log.ok('sign: đã ký lại ad-hoc ' + s.bundle)
  else if (!s.skipped) log.error('sign: ký lại thất bại: ' + s.err)

  clearStamp(cfg)
  log.ok('Đã xóa dấu trạng thái')
  log.warn('Cần khởi động lại Antigravity để trở về trạng thái nguyên bản')
  if (failures.length) {
    log.warn('Gỡ cài đặt còn mục chưa hoàn tất (mã thoát ' + EXIT.ACTION + '): ' + failures.join('; '))
  }
  return (failures.length || (!s.ok && !s.skipped)) ? EXIT.ACTION : EXIT.OK
}
