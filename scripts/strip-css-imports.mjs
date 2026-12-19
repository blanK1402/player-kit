// tsc keeps `import './X.css'` in the declaration files, but the CSS is one file in dist
// (player-kit.css, imported by the app as `@roger1402/player-kit/style.css`): drop those lines.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs'

const dist = new URL('../dist/', import.meta.url)
for (const name of readdirSync(dist)) {
  if (!name.endsWith('.d.ts')) continue
  const file = new URL(name, dist)
  const text = readFileSync(file, 'utf8')
  const kept = text.replace(/^import '\.\/[^']+\.css';\r?\n/gm, '')
  if (kept !== text) writeFileSync(file, kept)
}
