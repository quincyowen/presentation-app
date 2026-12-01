import { test } from 'node:test'
import assert from 'node:assert/strict'
import { cpuVariables } from '../src/cpu-vars.js'

test('numbers become percentages', () => {
	assert.deepEqual(cpuVariables({ processCPU: 23.4, systemCPU: 51.6 }), { cpu_app: '23%', cpu_system: '52%' })
	assert.deepEqual(cpuVariables({ processCPU: 0 }), { cpu_app: '0%', cpu_system: '' })
})

test('odd values are blank', () => {
	assert.deepEqual(cpuVariables({ processCPU: '20', systemCPU: -1 }), { cpu_app: '', cpu_system: '' })
	assert.deepEqual(cpuVariables({ processCPU: NaN, systemCPU: Infinity }), { cpu_app: '', cpu_system: '' })
	assert.deepEqual(cpuVariables(null), { cpu_app: '', cpu_system: '' })
})
