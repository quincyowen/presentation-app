// Runs node's test runner and fails unless every test passed, none failed,
// and at least --min tests ran. An empty test file counts as one passing test,
// so give --min the number of tests the file really has.
// Usage: node Scripts/node-test-strict.mjs [--min N] <test file>...
import { spawnSync } from 'node:child_process'

const args = process.argv.slice(2)
let min = 1
const minAt = args.indexOf('--min')
if (minAt !== -1) {
	min = Number(args[minAt + 1])
	args.splice(minAt, 2)
}
const result = spawnSync(process.execPath, ['--test', '--test-reporter=tap', ...args], { encoding: 'utf8' })
const output = (result.stdout || '') + (result.stderr || '')
process.stdout.write(output)
const count = (name) => Number((output.match(new RegExp(`^# ${name} (\\d+)$`, 'm')) || [])[1] ?? -1)
const pass = count('pass')
const fail = count('fail')
if (result.status !== 0 || fail !== 0 || pass < Math.max(1, min)) {
	console.error(`strict check failed: pass=${pass} fail=${fail}, need fail=0 and pass>=${Math.max(1, min)}`)
	process.exit(1)
}
