// Compila o aplicativo sem deixar no executável os caminhos deste PC.
import { spawnSync } from 'node:child_process'
import { homedir } from 'node:os'
import { join, resolve } from 'node:path'

const cargo = process.env.CARGO_HOME ?? join(homedir(), '.cargo')
const troca = [[resolve('.'), 'dimas-online'], [cargo, 'cargo'], [homedir(), 'casa']]
const RUSTFLAGS = ['-Clink-arg=/PDBALTPATH:%_PDB%', ...troca.map(([de, para]) => `--remap-path-prefix=${de}=${para}`)].join('\x1f')
const r = spawnSync('npx', ['tauri', 'build', '--no-bundle'], { stdio: 'inherit', shell: true, env: { ...process.env, CARGO_ENCODED_RUSTFLAGS: RUSTFLAGS } })
process.exit(r.status ?? 1)
