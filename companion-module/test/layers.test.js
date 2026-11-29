import { test } from 'node:test'
import assert from 'node:assert/strict'
import { LAYERS, clearLayerPath, layerChoices } from '../src/layers.js'

const ALL = ['screenColor', 'background', 'liveInput', 'slide', 'announcements', 'overlay', 'lowerThird', 'messages', 'mask', 'audio']

test('layer list', () => {
	assert.deepEqual(LAYERS, ALL)
})

test('clearLayerPath', () => {
	assert.equal(clearLayerPath('slide'), '/v1/layers/slide/clear')
	assert.equal(clearLayerPath('lowerThird'), '/v1/layers/lowerThird/clear')
	assert.equal(clearLayerPath('Slide'), null)
	assert.equal(clearLayerPath('../shutdown'), null)
	assert.equal(clearLayerPath(''), null)
	assert.equal(clearLayerPath(undefined), null)
})

test('layerChoices', () => {
	assert.deepEqual(layerChoices(), ALL.map((id) => ({ id, label: id })))
	assert.notEqual(layerChoices(), layerChoices())
})
