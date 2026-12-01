const { test } = require('node:test')
const assert = require('node:assert/strict')
const { ndiTitle } = require('../com.quincyowen.presentation.sdPlugin/ndi-title.js')

test('connections are summed', () => {
	assert.equal(ndiTitle({ outputs: [{ connections: 2 }, { connections: 1 }] }), 'NDI\n3')
	assert.equal(ndiTitle({ outputs: [{ connections: 2 }, null, { connections: '4' }, { connections: -1 }, { connections: 1.5 }] }), 'NDI\n2')
})

test('no outputs', () => {
	assert.equal(ndiTitle({ outputs: [] }), 'NDI\n0')
	assert.equal(ndiTitle({}), 'NDI\n0')
})

test('no response', () => {
	assert.equal(ndiTitle(null), '?')
	assert.equal(ndiTitle(undefined), '?')
})
