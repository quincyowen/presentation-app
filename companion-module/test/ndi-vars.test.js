import { test } from 'node:test'
import assert from 'node:assert/strict'
import { ndiVariables } from '../src/ndi-vars.js'

test('connections are summed and unwatched NDI outputs listed', () => {
	assert.deepEqual(ndiVariables({ outputs: [{ name: 'Main', kind: 'ndiFull', connections: 2 }, { name: ' Lyrics ', kind: 'ndiHX3', connections: 0 }, { name: 'Screen', kind: 'physicalDisplay', connections: 0 }, null] }), { ndi_connections: 2, ndi_unwatched: 'Lyrics' })
	assert.deepEqual(ndiVariables({ outputs: [{ name: 'A', kind: 'ndiFull', connections: 0 }, { name: 'B', kind: 'ndiFull', connections: 0 }] }), { ndi_connections: 0, ndi_unwatched: 'A, B' })
})

test('odd counts are ignored', () => {
	assert.deepEqual(ndiVariables({ outputs: [{ name: 'A', kind: 'ndiFull', connections: '3' }, { name: 'B', kind: 'ndiFull', connections: -1 }] }), { ndi_connections: 0, ndi_unwatched: '' })
})

test('no status', () => {
	assert.deepEqual(ndiVariables(null), { ndi_connections: 0, ndi_unwatched: '' })
	assert.deepEqual(ndiVariables({ outputs: 'x' }), { ndi_connections: 0, ndi_unwatched: '' })
})
