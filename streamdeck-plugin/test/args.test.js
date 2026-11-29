const { test } = require('node:test')
const assert = require('node:assert/strict')
const { parseArgs } = require('../com.quincyowen.presentation.sdPlugin/args.js')

test('Stream Deck launch arguments', () => {
	const argv = ['-port', '28196', '-pluginUUID', 'ABC', '-registerEvent', 'registerPlugin', '-info', '{"a":1}']
	assert.deepEqual(parseArgs(argv), { port: '28196', pluginUUID: 'ABC', registerEvent: 'registerPlugin', info: '{"a":1}' })
})

test('missing values become empty strings', () => {
	assert.deepEqual(parseArgs(['-port']), { port: '' })
	assert.deepEqual(parseArgs(['-a', '-b', 'x']), { a: '', b: 'x' })
})

test('stray values are ignored', () => {
	assert.deepEqual(parseArgs(['x', '-port', '1', 'y']), { port: '1' })
	assert.deepEqual(parseArgs([]), {})
	assert.deepEqual(parseArgs(undefined), {})
})
