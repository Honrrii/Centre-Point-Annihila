// Optional single-file edition for the table. No network access or npm install.
import { readFileSync, writeFileSync } from 'node:fs'
import { runInNewContext } from 'node:vm'
import assert from 'node:assert/strict'

const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8')
const [lands, secrets, beasts, schools, campaign, stats, regions] = runInNewContext(
  ['lore.js', 'regions.js', 'encounters.js'].map(read).join('\n') +
    '\n;[lands, secrets, beasts, schools, campaign, stats, regions]',
)
const entries = [...lands, ...secrets, ...beasts, ...schools, ...campaign]
assert.equal(new Set(entries.map((e) => e.name)).size, entries.length)
assert.equal(new Set(entries.map((e) => e.id)).size, entries.length)
assert.deepEqual([lands.length, secrets.length, beasts.length, schools.length], [32, 6, 60, 26])
assert.equal(campaign.filter((e) => e.kind === 'Calamity').length, 5)
for (const e of [...campaign, ...beasts]) assert.ok(lands[e.home], e.name)
for (const e of [...lands, ...secrets]) assert.ok(e.x > 0 && e.x < 1200 && e.y > 0 && e.y < 800, e.name)
for (const e of entries) assert.ok(Object.values(e).every(Boolean), e.name)
assert.equal(stats.length, beasts.length)
for (const row of stats) {
  assert.equal(row.scores.length, 6)
  assert.ok(row.scores.every((n) => Number.isInteger(n) && n >= 1 && n <= 30))
  assert.ok([row.ac, row.hp, row.hit, row.dc].every((n) => Number(n) > 0))
  assert.ok(row.strike.includes(' • ') && row.move.includes(' • '))
}
assert.equal(regions.length, lands.length + secrets.length)
const names = new Set()
for (const [label, rows] of regions) {
  assert.ok(label && rows.length)
  for (const [name, cr, ac, hp] of rows) {
    assert.ok(name && Number.isFinite(cr) && ac > 0 && hp > 0)
    names.add(name)
  }
}
assert.equal(names.size, 330)
console.log(
  'Validated',
  entries.length,
  'entries,',
  stats.length,
  'stat blocks and',
  names.size,
  'SRD references',
)

const styles = read('style.css').replace(/url\((assets\/[^)]+)\)/g, (_, path) => {
  const type = path.endsWith('.woff2') ? 'font/woff2' : 'image/webp'
  return (
    'url(data:' +
    type +
    ';base64,' +
    readFileSync(new URL(path, import.meta.url)).toString('base64') +
    ')'
  )
})
const licenses = ['cinzel', 'dm-sans', 'lucide']
  .map((s) => read('assets/' + s + '-license.txt'))
  .join('\n')
const html = read('index.html')
  .replace(/<link rel="stylesheet"[^>]*>/, () => '<style>' + styles + '</style>')
  .replace(/<script src="([^"]+)"><\/script>/g, (_, path) => '<script>' + read(path) + '</script>')
  .replace('</body>', () => '<!--\n' + licenses + '\n-->\n</body>')
writeFileSync(process.argv[2] || 'Annihila.html', html)
