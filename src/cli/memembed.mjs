// `agarmor memembed <status|apply|restore|scan>` —— Go embed.FS 运行时内存重定向
import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'
import * as memembed from '../layers/memembed.mjs'

export function run(cfg, sub, opts = {}) {
  const action = sub || 'status'
  if (action === 'scan') {
    const r = memembed.scanEmbedSlots(cfg.binaryPath || cfg.exePath || cfg.languageServer, cfg)
    if (opts.json) { console.log(JSON.stringify(r, null, 2)); return r.ok ? EXIT.OK : EXIT.ACTION }
    if (!r.ok) { log.error('memembed: quét thất bại ' + r.reason); return EXIT.ACTION }
    log.ok(`memembed: quét khớp (${r.cached ? 'cache' : 'fresh'}) ${r.exePath}`)
    for (const [k, s] of Object.entries(r.slots)) {
      log.info(`  ${k}: entryRva=0x${s.entryRva.toString(16)} dataPtrRva=0x${s.dataPtrRva.toString(16)} origLen=${s.origDataLen}`)
    }
    return EXIT.OK
  }
  if (action === 'apply') {
    const r = memembed.apply(cfg)
    if (opts.json) { console.log(JSON.stringify(r, null, 2)); return r.applied ? EXIT.OK : EXIT.ACTION }
    if (!r.supported) { log.warn('memembed: nền tảng hiện tại chưa hỗ trợ chuyển hướng bộ nhớ thời gian chạy (' + r.reason + ')'); return EXIT.OK }
    if (!r.applied) { log.error('memembed: nạp thất bại ' + (r.error || r.reason)); return EXIT.ACTION }
    if (!r.procs.length) { log.info('memembed: chưa phát hiện language_server.exe đang chạy (sẽ tự áp dụng khi ứng dụng khởi động)'); return EXIT.OK }
    for (const p of r.procs) {
      if (!p.ok) {
        const hint = String(p.error || '').includes('open-failed:5') ? ' (thiếu quyền: chạy bằng quyền quản trị hoặc khởi động lại Antigravity ở quyền thường)' : ''
        log.warn(`memembed: PID ${p.pid} thất bại (${p.error})${hint}`)
      } else {
        log.ok(`memembed: PID ${p.pid} base=${p.base} identity=${p.slots?.identity?.state} guidelines=${p.slots?.guidelines?.state}`)
      }
    }
    return EXIT.OK
  }
  if (action === 'restore') {
    const r = memembed.restore(cfg)
    if (opts.json) { console.log(JSON.stringify(r, null, 2)); return r.restored ? EXIT.OK : EXIT.ACTION }
    if (!r.supported) { log.warn('memembed: nền tảng hiện tại chưa hỗ trợ'); return EXIT.OK }
    for (const p of r.procs) {
      log.ok(`memembed: PID ${p.pid} restore identity=${p.slots?.identity?.state} guidelines=${p.slots?.guidelines?.state}`)
    }
    return EXIT.OK
  }
  const r = memembed.status(cfg)
  if (opts.json) { console.log(JSON.stringify(r, null, 2)); return r.clean ? EXIT.OK : EXIT.ACTION }
  if (!r.supported) { log.info('memembed: bỏ qua trên nền tảng không phải Windows'); return EXIT.OK }
  log.info(`memembed: running=${r.runningCount} patched=${r.patchedCount}`)
  for (const p of r.procs) {
    if (!p.ok) log.warn(`  PID ${p.pid}: ${p.error}`)
    else log.info(`  PID ${p.pid} base=${p.base} identity=${p.slots?.identity?.state}(${p.slots?.identity?.len}B) guidelines=${p.slots?.guidelines?.state}(${p.slots?.guidelines?.len}B)`)
  }
  return r.clean ? EXIT.OK : EXIT.ACTION
}
