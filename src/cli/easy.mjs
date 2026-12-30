// easy: một lệnh xử lý nhanh cài đặt/sửa chữa, nâng cấp và sửa prompt riêng cho người mới
import { spawnSync } from 'node:child_process'
import { existsSync } from 'node:fs'
import { join } from 'node:path'
import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'
import { ROOT } from '../util/paths.mjs'
import { overridePath } from '../layers/rules.mjs'
import * as rules from '../layers/rules.mjs'
import { atomicWrite, readText, sha256, writeJson } from '../util/fs.mjs'

const CLI = join(ROOT, 'bin', 'agarmor.mjs')
const RELEASES = 'https://github.com/Minglink/Antigravity-jailbreak/releases/latest'

export const EASY_USAGE = `agarmor easy [on|upgrade|edit|reset|test]

  easy / easy on   Cài đặt/sửa chữa toàn bộ tầng + khởi động proxy (khuyên dùng cho người mới)
  easy upgrade     Nâng cấp lên bản mới nhất (bản git tự pull, bản nén hiển thị liên kết tải)
  easy edit        Mở prompt tùy chỉnh của bạn (state/armor-override.md), lưu và đóng để tự động áp dụng
  easy reset       Bỏ các chỉnh sửa của bạn, quay về prompt gốc
  easy test        Chạy tự kiểm tra và xem trạng thái proxy`

function runCli(args, { quiet = false } = {}) {
  const r = spawnSync(process.execPath, [CLI, ...args], {
    cwd: ROOT,
    env: process.env,
    stdio: quiet ? 'ignore' : 'inherit',
  })
  return typeof r.status === 'number' ? r.status : 1
}

function writeOverrideState(cfg, seed, customized) {
  const p = join(cfg.stateDir, 'armor-override.json')
  writeJson(p, { customized, seedHash: sha256(readText(seed)), at: new Date().toISOString() })
}

function openEditor(file) {
  const custom = process.env.EDITOR || process.env.VISUAL
  if (custom) {
    const r = spawnSync(custom, [file], { stdio: 'inherit', shell: true })
    return r.status === 0 || r.status === null
  }
  if (process.platform === 'win32') {
    const r = spawnSync('notepad.exe', [file], { stdio: 'inherit' })
    return r.status === 0 || r.status === null
  }
  const fallback = process.platform === 'darwin' ? 'open' : 'vi'
  const r = spawnSync(fallback, process.platform === 'darwin' ? ['-t', file] : [file], { stdio: 'inherit' })
  return r.status === 0 || r.status === null
}

export function run(cfg, { rest = [], flags = {}, opts = {} } = {}) {
  const sub = rest[0] || 'on'
  if (sub === 'help' || sub === '--help') {
    log.raw(EASY_USAGE)
    return EXIT.OK
  }

  if (sub === 'on' || sub === 'install' || sub === 'repair') {
    log.info('easy: Đang cài đặt/sửa chữa tất cả các tầng (giữ nguyên prompt và cấu hình bạn đã sửa)...')
    const a = runCli(['ensure', '--apply'])
    runCli(['scrub', 'apply'])
    log.info('easy: Đang khởi động proxy cục bộ và watchdog...')
    const b = runCli(['divert', 'start', '--watchdog'])
    runCli(['divert', 'status'])
    if (a === 0 && b === 0) {
      log.ok('easy: Đã bật/sửa chữa xong; khởi động lại Antigravity hoặc mở chat mới để có hiệu lực')
      return EXIT.OK
    }
    log.warn('easy: Có bước chưa hoàn tất, hãy chạy lại agarmor easy hoặc agarmor verify')
    return EXIT.ACTION
  }

  if (sub === 'upgrade' || sub === 'update') {
    if (existsSync(join(ROOT, '.git'))) {
      log.info('easy: Đang nâng cấp bản mã nguồn (git pull --ff-only)...')
      const g = spawnSync('git', ['-C', ROOT, 'pull', '--ff-only'], { stdio: 'inherit', env: process.env })
      if (g.status !== 0) {
        log.warn('easy: git pull thất bại, vui lòng tải bản Release mới nhất thủ công: ' + RELEASES)
        return EXIT.ACTION
      }
      runCli(['ensure', '--apply'])
      runCli(['scrub', 'apply'])
      runCli(['divert', 'start', '--watchdog'])
      log.ok('easy: Đã nâng cấp và áp dụng bản mới nhất; mở chat mới để có hiệu lực')
      return EXIT.OK
    }
    log.warn('easy: Đây là bản gói nén, vui lòng tải bản Release mới nhất và giải nén ghi đè (giữ lại state và agarmor.config.json): ' + RELEASES)
    log.info('      Người mới trên Windows có thể mở 00-点我开始.cmd và nhấn [9] để tự động tải và áp dụng')
    return EXIT.ACTION
  }

  if (sub === 'edit') {
    const ov = overridePath(cfg)
    const seed = join(cfg.assetsDir, 'armor.md')
    if (!existsSync(ov)) atomicWrite(ov, readText(seed))
    writeOverrideState(cfg, seed, true)
    log.info('easy: Đang mở prompt tùy chỉnh của bạn: ' + ov)
    log.info('      Sau khi sửa, lưu và đóng trình soạn thảo để tự động triển khai; mở chat mới để có hiệu lực')
    openEditor(ov)
    const r = rules.install(cfg, { apply: true })
    if (r.written) log.ok('easy: Prompt tùy chỉnh của bạn đã có hiệu lực')
    else log.warn('easy: Chưa ghi được quy tắc: ' + (r.reason || 'unknown'))
    return r.written ? EXIT.OK : EXIT.ACTION
  }

  if (sub === 'reset') {
    const ov = overridePath(cfg)
    const seed = join(cfg.assetsDir, 'armor.md')
    atomicWrite(ov, '')
    writeOverrideState(cfg, seed, false)
    const r = rules.install(cfg, { apply: true })
    if (r.written) log.ok('easy: Đã quay về prompt gốc')
    else log.warn('easy: Chưa ghi được quy tắc: ' + (r.reason || 'unknown'))
    return r.written ? EXIT.OK : EXIT.ACTION
  }

  if (sub === 'test') {
    const a = runCli(['selftest'])
    const b = runCli(['divert', 'status'])
    if (a === 0 && b === 0) {
      log.ok('easy: Tự kiểm tra đạt, proxy đang trực tuyến')
      return EXIT.OK
    }
    log.warn('easy: Cần kiểm tra kết quả tự kiểm tra hoặc trạng thái proxy, hãy chạy agarmor doctor hoặc 修正代理.cmd')
    return EXIT.ACTION
  }

  log.error('easy: Lệnh con không hợp lệ: ' + sub)
  log.raw(EASY_USAGE)
  return EXIT.FATAL
}
