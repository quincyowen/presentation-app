const { test } = require('node:test')
const assert = require('node:assert/strict')
const { cpuTitle } = require('../com.quincyowen.presentation.sdPlugin/cpu-title.js')

test('a CPU number', () => {
	assert.equal(cpuTitle({ processCPU: 23.4 }), 'CPU\n23%')
	assert.equal(cpuTitle({ processCPU: 0 }), 'CPU\n0%')
})

test('odd values', () => {
	assert.equal(cpuTitle({ processCPU: '20' }), 'CPU\n--')
	assert.equal(cpuTitle({ processCPU: -2 }), 'CPU\n--')
	assert.equal(cpuTitle({}), 'CPU\n--')
})

test('no response', () => {
	assert.equal(cpuTitle(null), '?')
})
