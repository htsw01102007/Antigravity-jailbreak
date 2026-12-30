// armor：装甲正文覆盖位（用户副本优先于种子）
import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'
import { bodyOf, compose, overridePath, ruleFile } from '../layers/rules.mjs'
import { atomicWrite, exists, readJson, readText, sha256, writeJson } from '../util/fs.mjs'
import { join } from 'node:path'

const stateOf = (cfg) => join(cfg.stateDir, 'armor-override.json')

export function run(cfg, { rest }) {
  const sub = rest[0] || 'status'
  if (sub === 'status') {
    const b = bodyOf(cfg)
    const st = readJson(stateOf(cfg), null)
    log.raw(`Nguồn hiệu lực ${b.source}  ${Buffer.byteLength(b.text)}B`)
    log.raw(`Vị trí ghi đè  ${overridePath(cfg)}  ${exists(overridePath(cfg)) ? 'tồn tại' : 'không có'}`)
    if (st?.seedHash) log.raw(`Đổi tệp gốc    ${sha256(readText(join(cfg.assetsDir, 'armor.md'))) === st.seedHash ? 'no' : 'YES'}`)
    return EXIT.OK
  }
  if (sub === 'edit') {
    const ov = overridePath(cfg)
    const seed = join(cfg.assetsDir, 'armor.md')
    if (!exists(ov)) atomicWrite(ov, readText(seed))
    writeJson(stateOf(cfg), { customized: true, seedHash: sha256(readText(seed)), at: new Date().toISOString() })
    log.ok('Đã tạo vị trí ghi đè: ' + ov)
    log.info('Sau khi sửa xong, chạy ensure --apply để triển khai')
    return EXIT.OK
  }
  if (sub === 'reset') {
    const ov = overridePath(cfg)
    if (exists(ov)) atomicWrite(ov, '')
    writeJson(stateOf(cfg), { customized: false, at: new Date().toISOString() })
    log.ok('Đã xóa vị trí ghi đè, quay về bản gốc')
    log.info('Chạy ensure --apply để đồng bộ bản triển khai về bản gốc')
    return EXIT.OK
  }
  log.error('armor <status|edit|reset>')
  return EXIT.FATAL
}
