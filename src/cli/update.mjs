// update：更新器冻结 / 解冻
import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'
import { status, freeze, unfreeze } from '../layers/update.mjs'

export function run(cfg, { flags, rest }) {
  const sub = rest[0] || 'status'

  if (sub === 'status') {
    const st = status(cfg)
    if (flags.json) { console.log(JSON.stringify(st, null, 2)); return st.pending ? EXIT.ACTION : EXIT.OK }
    log.raw('Trình cập nhật: ' + (st.frozen === null ? 'không rõ (thiếu yml)' : st.frozen ? 'đã đóng băng' : 'chưa đóng băng') + '  ảnh chụp gốc=' + (st.hasPristine ? 'có' : 'không'))
    for (const n of st.notes) log.raw('  - ' + n)
    return st.pending ? EXIT.ACTION : EXIT.OK
  }

  if (sub === 'freeze') {
    const r = freeze(cfg, { apply: flags.apply, withHosts: Boolean(flags['with-hosts']), withAcl: Boolean(flags['with-acl']) })
    if (!r.ok) { log.error('Đóng băng thất bại: ' + r.reason); return EXIT.ACTION }
    if (!flags.apply) { log.warn('dry-run; thêm --apply để thực thi'); return EXIT.ACTION }
    log.ok('Đã đóng băng; khi muốn nâng cấp hãy chạy agarmor update unfreeze --apply trước')
    return EXIT.OK
  }

  if (sub === 'unfreeze') {
    const r = unfreeze(cfg, { apply: flags.apply })
    if (!r.ok) { log.error('Mở khóa thất bại: ' + r.reason); return EXIT.ACTION }
    if (!flags.apply) { log.warn('dry-run; thêm --apply để thực thi'); return EXIT.ACTION }
    log.ok('Đã mở khóa; sau khi nâng cấp xong nhớ chạy lại reanchor + install')
    return EXIT.OK
  }

  log.error('update <status|freeze|unfreeze>')
  return EXIT.FATAL
}
