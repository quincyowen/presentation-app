import { InstanceBase, InstanceStatus, runEntrypoint } from '@companion-module/base'
import { liveInputRequest } from './live-input.js'
import { buildPresets } from './presets.js'
import { baseURL } from './config.js'
import { parseLive, isLayerCleared } from './live-state.js'
import { variableValues } from './variables.js'
import { clearLayerPath, layerChoices } from './layers.js'
import { clearToLogo, loadDemoService, stageMessage, startTimer, clearTimer, autoAdvance } from './requests.js'
import { transitionRequest } from './transition.js'
import { timerVariables } from './timer-vars.js'
import { maskRequest } from './mask.js'
import { goToSlideRequest, goToItemRequest } from './go.js'
import { layerTextRequest } from './text-request.js'
import { lookRequest, propRequest } from './look-prop.js'
import { switchWorkspaceRequest } from './workspace-request.js'
import { totalDropped, droppingOutputs } from './output-health.js'
import { layerColorRequest } from './color-request.js'
import { alphaModeRequest } from './alpha-request.js'
import { checklistSummary } from './checklist.js'
import { cueChoices, workspaceChoices } from './choices.js'
import { fireCueRequest } from './cue-request.js'
import { moveItemRequest } from './item-move.js'
import { filledMessageRequest } from './message-request.js'
import { scriptureRequest } from './scripture-request.js'
import { sundayLockRequest } from './sunday-lock.js'
import { transportJumpRequest } from './transport-jump.js'
import { transportToggleRequest } from './transport-toggle.js'
import { untilTimerRequest } from './until-timer.js'
import { addItemRequest } from './add-item.js'
import { audioDeviceChoices, audioDeviceRequest } from './audio-device.js'
import { displaySummary } from './display-summary.js'
import { liveText } from './live-text.js'
import { previewVariables } from './preview-vars.js'
import { transportFadeRequest } from './transport-fade.js'
import { transportExtraVariables } from './transport-vars.js'
import { outputChoices } from './output-choices.js'
import { timerChoices } from './timer-choices.js'
import { presetChoices } from './preset-choices.js'
import { sourceChoices } from './source-choices.js'
import { outputPresetRequest } from './preset-request.js'
import { inputSourceRequest } from './input-source-request.js'
import { hexColorRequest } from './hex-color-request.js'
import { cameraInputRequest } from './camera-input-request.js'
import { cameraChoices } from './camera-choices.js'
import { inputVariables } from './input-vars.js'
import { ndiVariables } from './ndi-vars.js'
import { cpuVariables } from './cpu-vars.js'
import { deleteItemRequest } from './delete-item-request.js'
import { planningSyncRequest } from './planning-sync-request.js'
import { audioRequest } from './audio-request.js'
import { statusVariables } from './status-vars.js'
import { itemStepRequest } from './item-step-request.js'
import { timerOverrun } from './timer-overrun.js'
import { listMedia, importMedia, setBackground, toggleLogo } from './media-actions.js'

const post = (path) => ({ method: 'POST', path, body: {} })

const simpleActions = {
	next: { name: 'Next slide', request: () => post('/v1/next') },
	previous: { name: 'Previous slide', request: () => post('/v1/previous') },
	clear_all: { name: 'Clear all', request: () => post('/v1/clear') },
	clear_to_logo: { name: 'Clear to logo', request: clearToLogo },
	load_demo: { name: 'Load the demo service', request: loadDemoService },
	transport_play: { name: 'Play tracks', request: () => post('/v1/transport/play') },
	transport_stop: { name: 'Stop tracks', request: () => post('/v1/transport/stop') },
	next_item: { name: 'Next plan item', request: () => itemStepRequest('next') },
	previous_item: { name: 'Previous plan item', request: () => itemStepRequest('previous') },
}

function allStatusVariables(status) {
	return { ...statusVariables(status), ...inputVariables(status), ...ndiVariables(status), ...cpuVariables(status) }
}

const BASE_VARIABLES = [
	{ variableId: 'live_title', name: 'Program title' },
	{ variableId: 'live_section', name: 'Program section' },
	{ variableId: 'live_index', name: 'Program slide index' },
	{ variableId: 'preview_index', name: 'Preview slide index' },
	{ variableId: 'slide_count', name: 'Slide count' },
	{ variableId: 'service', name: 'Service title' },
	{ variableId: 'track_section', name: 'Track section' },
	{ variableId: 'track_queued', name: 'Queued section' },
	{ variableId: 'track_playing', name: 'Tracks playing' },
	{ variableId: 'dropped_frames', name: 'Dropped output frames' },
	{ variableId: 'dropping_outputs', name: 'Outputs dropping frames' },
	{ variableId: 'checklist_passed', name: 'Checklist items passing' },
	{ variableId: 'checklist_total', name: 'Checklist items' },
	{ variableId: 'checklist_failing', name: 'Checklist items failing' },
	{ variableId: 'preview_title', name: 'Preview title' },
	{ variableId: 'preview_section', name: 'Preview section' },
	{ variableId: 'slides_left', name: 'Slides left after program' },
	{ variableId: 'live_text', name: 'Program lyrics on one line' },
	{ variableId: 'track_loop', name: 'Track loop (on/off)' },
	{ variableId: 'track_vamp', name: 'Track vamp (on/off)' },
	{ variableId: 'track_immediate', name: 'Immediate jumps (on/off)' },
	{ variableId: 'track_time', name: 'Track time (M:SS)' },
	{ variableId: 'display_count', name: 'Connected displays' },
	{ variableId: 'displays', name: 'Display names and sizes' },
	{ variableId: 'audio_playing', name: 'Audio playing (yes/no)' },
	{ variableId: 'stage_message', name: 'Stage message' },
	{ variableId: 'input_name', name: 'Live input name' },
	{ variableId: 'input_connected', name: 'Live input connected (yes/no)' },
	{ variableId: 'input_latency_ms', name: 'Live input latency (ms)' },
	{ variableId: 'input_dropped', name: 'Live input dropped frames' },
	{ variableId: 'input_quality', name: 'Live input NDI quality' },
	{ variableId: 'ndi_connections', name: 'NDI receivers connected' },
	{ variableId: 'ndi_unwatched', name: 'NDI outputs nobody is watching' },
	{ variableId: 'cpu_app', name: 'App CPU' },
	{ variableId: 'cpu_system', name: 'System CPU' },
]

const CHECKLIST_EVERY = 5

const textOption = (id, label, fallback = '') => ({ type: 'textinput', id, label, default: fallback })
const numberOption = (id, label, fallback, min, max, step = 1) => ({ type: 'number', id, label, default: fallback, min, max, step })
const checkboxOption = (id, label, fallback) => ({ type: 'checkbox', id, label, default: fallback })

class PresentationInstance extends InstanceBase {
	constructor(internal) {
		super(internal)
		this.config = { host: '127.0.0.1', port: 8742 }
		this.pollTimer = null
		this.pollGeneration = 0
		this.pollInFlight = false
		this.liveState = parseLive(null)
		this.dropped = 0
		this.timerIds = ''
		this.ticks = 0
		this.checklist = checklistSummary(null)
		this.cues = []
		this.workspaces = []
		this.audioDevices = []
		this.outputs = []
		this.timers = []
		this.presets = []
		this.sources = []
		this.cameras = []
		this.displays = displaySummary(null)
		this.timersJSON = null
		this.statusVars = allStatusVariables(null)
	}

	async init(config) {
		this.config = { ...this.config, ...config }
		this.updateStatus(InstanceStatus.Connecting)
		this.setActionDefinitions(this.actionDefinitions())
		this.setFeedbackDefinitions(this.feedbackDefinitions())
		this.setPresetDefinitions(buildPresets())
		this.setVariableDefinitions(BASE_VARIABLES)
		this.startPoll()
		this.loadChoices()
	}

	async loadChoices() {
		const paths = ['/v1/cues', '/v1/workspaces', '/v1/audio/devices', '/v1/outputs', '/v1/timers', '/v1/presets', '/v1/inputs/sources', '/v1/inputs/cameras']
		const [cues, workspaces, devices, outputs, timers, presets, sources, cameras] = await Promise.all(paths.map((path) => this.getJSON(path).catch(() => null)))
		this.cues = cueChoices(cues)
		this.workspaces = workspaceChoices(workspaces)
		this.audioDevices = audioDeviceChoices(devices)
		this.outputs = outputChoices(outputs)
		this.timers = timerChoices(timers)
		this.presets = presetChoices(presets)
		this.sources = sourceChoices(sources)
		this.cameras = cameraChoices(cameras)
		this.setActionDefinitions(this.actionDefinitions())
	}

	async destroy() {
		if (this.pollTimer) clearInterval(this.pollTimer)
	}

	async configUpdated(config) {
		this.config = { ...this.config, ...config }
		this.startPoll()
		this.loadChoices()
	}

	getConfigFields() {
		return [
			{ type: 'textinput', id: 'host', label: 'Host', default: '127.0.0.1', width: 8 },
			{ type: 'number', id: 'port', label: 'Port', default: 8742, min: 1, max: 65535, width: 4 },
		]
	}

	baseURL() {
		return baseURL(this.config)
	}

	actionDefinitions() {
		const definitions = {}
		for (const [id, action] of Object.entries(simpleActions)) {
			definitions[id] = { name: action.name, options: [], callback: async () => this.send(action.request()) }
		}
		const define = (id, name, options, build) => {
			definitions[id] = {
				name,
				options,
				callback: async (event) => {
					let request
					try {
						request = build(event.options)
					} catch (error) {
						this.log('warn', `${name}: ${error.message}`)
						return
					}
					if (request) await this.send(request)
					else this.log('warn', `${name}: nothing to send for these options`)
				},
			}
		}
		const layerDropdown = { type: 'dropdown', id: 'layer', label: 'Layer', default: 'slide', choices: layerChoices() }

		define('go_to_slide', 'Go to slide', [numberOption('slide', 'Slide index', 0, 0, 9999)], (o) => goToSlideRequest(o.slide))
		define('go_to_item', 'Go to plan item', [numberOption('item', 'Item index', 0, 0, 9999)], (o) => goToItemRequest(o.item))
		define('clear_layer', 'Clear layer', [layerDropdown], (o) => {
			const path = clearLayerPath(o.layer)
			return path ? post(path) : null
		})
		define('set_transition', 'Set layer transition', [
			layerDropdown,
			{ type: 'dropdown', id: 'kind', label: 'Transition', default: 'dissolve', choices: ['cut', 'dissolve', 'wipe'].map((id) => ({ id, label: id })) },
			numberOption('duration', 'Seconds', 0.5, 0, 10, 0.1),
		], (o) => transitionRequest(o.layer, o.kind, o.duration))
		define('layer_text', 'Set layer text', [
			{ type: 'dropdown', id: 'layer', label: 'Layer', default: 'announcements', choices: ['announcements', 'overlay', 'messages'].map((id) => ({ id, label: id })) },
			textOption('text', 'Text'),
		], (o) => layerTextRequest(o.layer, o.text))
		define('layer_color', 'Set layer color', [
			{ type: 'dropdown', id: 'layer', label: 'Layer', default: 'screenColor', choices: ['screenColor', 'background'].map((id) => ({ id, label: id })) },
			numberOption('r', 'Red (0-255)', 0, 0, 255),
			numberOption('g', 'Green (0-255)', 0, 0, 255),
			numberOption('b', 'Blue (0-255)', 0, 0, 255),
		], (o) => layerColorRequest(o.layer, o.r, o.g, o.b))
		define('layer_color_hex', 'Set layer color (hex)', [
			{ type: 'dropdown', id: 'layer', label: 'Layer', default: 'screenColor', choices: ['screenColor', 'background'].map((id) => ({ id, label: id })) },
			textOption('hex', 'Hex color (#RRGGBB)', '#000000'),
		], (o) => hexColorRequest(o.layer, o.hex))
		define('mask', 'Edge mask', [checkboxOption('enabled', 'On', true), numberOption('inset', 'Inset (0-0.45)', 0.08, 0, 0.45, 0.01)], (o) => maskRequest(o.enabled !== false, o.inset))
		define('pick_look', 'Pick Look', [textOption('name', 'Look name', 'Audience')], (o) => lookRequest(o.name))
		define('show_prop', 'Show Prop', [textOption('name', 'Prop name')], (o) => propRequest(o.name))
		define('switch_workspace', 'Switch workspace', [{ type: 'dropdown', id: 'slug', label: 'Workspace', default: this.workspaces[0]?.id ?? 'sunday-services', choices: this.workspaces, allowCustom: true }], (o) => switchWorkspaceRequest(o.slug))
		define('stage_message', 'Stage message', [textOption('text', 'Message')], (o) => stageMessage(o.text))
		define('start_timer', 'Start timer', [
			textOption('name', 'Timer name', 'Sermon'),
			{ type: 'dropdown', id: 'mode', label: 'Mode', default: 'countdown', choices: [{ id: 'countdown', label: 'Count down' }, { id: 'elapsed', label: 'Count up' }] },
			numberOption('seconds', 'Seconds', 1800, 0, 86400),
		], (o) => startTimer(o))
		define('clear_timer', 'Clear timer', [{ type: 'dropdown', id: 'name', label: 'Timer', default: this.timers[0]?.id ?? 'Sermon', choices: this.timers, allowCustom: true }], (o) => clearTimer(o.name))
		define('auto_advance', 'Auto-advance slides', [numberOption('seconds', 'Seconds (0 = off)', 0, 0, 600, 0.5)], (o) => autoAdvance(o.seconds))
		define('live_input', 'Live input: NDI address', [
			textOption('address', 'Address (IP or IP:port)'),
			{ type: 'dropdown', id: 'bandwidth', label: 'Quality', default: 'full', choices: [{ id: 'full', label: 'Full' }, { id: 'low', label: 'Low (preview)' }] },
		], (o) => liveInputRequest({ address: o.address, bandwidth: o.bandwidth }))
		define('live_source', 'Live input: NDI source', [
			{ type: 'dropdown', id: 'source', label: 'Source', default: this.sources[0]?.id ?? '', choices: this.sources, allowCustom: true },
			{ type: 'dropdown', id: 'bandwidth', label: 'Quality', default: 'full', choices: [{ id: 'full', label: 'Full' }, { id: 'low', label: 'Low (preview)' }] },
		], (o) => inputSourceRequest(o.source, o.bandwidth))
		define('live_camera', 'Live input: camera', [{ type: 'dropdown', id: 'device', label: 'Camera', default: this.cameras[0]?.id ?? '', choices: this.cameras, allowCustom: true }, textOption('name', 'Label (optional)')], (o) => cameraInputRequest(o.device, o.name))
		define('show_scripture', 'Show scripture', [textOption('reference', 'Reference', 'jn 3 16-18')], (o) => scriptureRequest(o.reference))
		define('show_message', 'Show message template', [
			textOption('template', 'Template', 'Parent of {child}, please come to the nursery'),
			textOption('field', 'Field name', 'child'),
			textOption('value', 'Field value'),
		], (o) => {
			const field = String(o.field ?? '').trim()
			return filledMessageRequest(o.template, field ? { [field]: String(o.value ?? '') } : {})
		})
		define('transport_jump', 'Jump to section', [textOption('section', 'Section', 'Chorus'), checkboxOption('immediate', 'Jump now', false)], (o) => transportJumpRequest(o.section, o.immediate === true))
		define('transport_loop', 'Loop section', [checkboxOption('enabled', 'Loop', true)], (o) => transportToggleRequest('loop', o.enabled !== false))
		define('transport_vamp', 'Vamp section', [checkboxOption('enabled', 'Hold', true)], (o) => transportToggleRequest('vamp', o.enabled !== false))
		define('transport_immediate', 'Jump sections immediately', [checkboxOption('enabled', 'Immediate', true)], (o) => transportToggleRequest('immediate', o.enabled !== false))
		define('fire_cue', 'Fire cue', [{ type: 'dropdown', id: 'cue', label: 'Cue', default: this.cues[0]?.id ?? 'blackout', choices: this.cues, allowCustom: true }], (o) => fireCueRequest(o.cue))
		define('sunday_lock', 'Sunday lock', [{ type: 'dropdown', id: 'value', label: 'Lock', default: 'on', choices: [{ id: 'on', label: 'On' }, { id: 'off', label: 'Off' }] }], (o) => sundayLockRequest(o.value))
		define('until_timer', 'Start timer to a clock time', [textOption('name', 'Timer name', 'Service start'), textOption('time', 'Time (24h HH:MM)', '10:30')], (o) => untilTimerRequest(o.name, o.time, new Date()))
		define('output_alpha', 'Output alpha mode', [
			{ type: 'dropdown', id: 'output', label: 'Output', default: this.outputs[0]?.id ?? '', choices: this.outputs, allowCustom: true },
			{ type: 'dropdown', id: 'mode', label: 'Alpha', default: 'straight', choices: [{ id: 'straight', label: 'Straight' }, { id: 'premultiplied', label: 'Premultiplied' }] },
		], (o) => alphaModeRequest(o.output, o.mode))
		define('output_preset', 'Apply output preset', [
			{ type: 'dropdown', id: 'output', label: 'Output', default: this.outputs[0]?.id ?? '', choices: this.outputs, allowCustom: true },
			{ type: 'dropdown', id: 'preset', label: 'Preset', default: this.presets[0]?.id ?? '', choices: this.presets, allowCustom: true },
		], (o) => outputPresetRequest(o.output, o.preset))
		define('move_item', 'Move plan item', [
			textOption('id', 'Item id'),
			{ type: 'dropdown', id: 'direction', label: 'Direction', default: -1, choices: [{ id: -1, label: 'Up' }, { id: 1, label: 'Down' }] },
		], (o) => moveItemRequest(o.id, o.direction))
		define('transport_fade', 'Fade out tracks', [textOption('seconds', 'Seconds (blank = app default)')], (o) => transportFadeRequest(o.seconds))
		define('audio_device', 'Audio output device', [{ type: 'dropdown', id: 'device', label: 'Device', default: this.audioDevices[0]?.id ?? '', choices: this.audioDevices, allowCustom: true }], (o) => audioDeviceRequest(o.device))
		define('add_item', 'Add plan item', [
			textOption('title', 'Title', 'Announcement'),
			{ type: 'dropdown', id: 'type', label: 'Type', default: 'announcement', choices: ['song', 'scripture', 'sermon', 'announcement', 'header', 'media', 'other'].map((id) => ({ id, label: id })) },
		], (o) => addItemRequest(o.title, o.type))
		define('go_section', 'Go to section in the live item', [textOption('section', 'Section', 'Chorus')], (o) => {
			const section = typeof o.section === 'string' ? o.section.trim() : ''
			return section ? { method: 'POST', path: '/v1/go/section', body: { section } } : null
		})
		define('audio', 'Audio bin', [{ type: 'dropdown', id: 'mode', label: 'Audio', default: 'play', choices: [{ id: 'play', label: 'Play' }, { id: 'bed', label: 'Play as bed' }, { id: 'stop', label: 'Stop' }] }], (o) => audioRequest(o.mode))
		define('delete_item', 'Delete plan item', [textOption('id', 'Item id')], (o) => deleteItemRequest(o.id))
		define('planning_sync', 'Sync plan from planning app', [textOption('url', 'Plan link (https://...)')], (o) => planningSyncRequest(o.url))
		define('list_media', 'List media', [
			textOption('query', 'Search'),
			{ type: 'dropdown', id: 'kind', label: 'Type', default: 'all', choices: ['all', 'image', 'video', 'audio'].map((id) => ({ id, label: id })) },
		], (o) => listMedia(o))
		define('import_media', 'Import media', [
			textOption('path', 'File or folder path'),
			{ type: 'dropdown', id: 'role', label: 'Import as', default: 'media', choices: [{ id: 'media', label: 'Media' }, { id: 'logo', label: 'Logo' }] },
		], (o) => importMedia(o.path, o.role))
		define('set_background', 'Set background', [
			textOption('id', 'Media id'),
			numberOption('item', 'Service item index', 0, 0, 999),
			textOption('slide', 'Slide id (optional)'),
		], (o) => setBackground(o))
		define('toggle_logo', 'Toggle logo', [], () => toggleLogo())
		return definitions
	}

	feedbackDefinitions() {
		return {
			has_program: {
				type: 'boolean',
				name: 'Program has a title',
				defaultStyle: { color: 0xffffff, bgcolor: 0x226622 },
				options: [],
				callback: () => Boolean(this.liveState.title),
			},
			layer_cleared: {
				type: 'boolean',
				name: 'Layer is cleared',
				defaultStyle: { color: 0xffffff, bgcolor: 0x444444 },
				options: [{ type: 'dropdown', id: 'layer', label: 'Layer', default: 'slide', choices: layerChoices() }],
				callback: (feedback) => isLayerCleared(this.liveState, feedback.options.layer),
			},
			frames_dropping: {
				type: 'boolean',
				name: 'Outputs are dropping frames',
				defaultStyle: { color: 0xffffff, bgcolor: 0xaa0000 },
				options: [],
				callback: () => this.dropped > 0,
			},
			tracks_playing: {
				type: 'boolean',
				name: 'Tracks are playing',
				defaultStyle: { color: 0xffffff, bgcolor: 0x884400 },
				options: [],
				callback: () => this.getVariableValue('track_playing') === 'yes',
			},
			section_queued: {
				type: 'boolean',
				name: 'A section jump is queued',
				defaultStyle: { color: 0x111111, bgcolor: 0xffaa00 },
				options: [],
				callback: () => Boolean(this.getVariableValue('track_queued')),
			},
			transport_flag: {
				type: 'boolean',
				name: 'Track loop, vamp or immediate is on',
				defaultStyle: { color: 0x111111, bgcolor: 0xffaa00 },
				options: [{ type: 'dropdown', id: 'flag', label: 'Mode', default: 'track_loop', choices: [{ id: 'track_loop', label: 'Loop' }, { id: 'track_vamp', label: 'Vamp' }, { id: 'track_immediate', label: 'Immediate' }] }],
				callback: (feedback) => this.getVariableValue(feedback.options.flag) === 'on',
			},
			checklist_ok: {
				type: 'boolean',
				name: 'Checklist is all clear',
				defaultStyle: { color: 0xffffff, bgcolor: 0x226622 },
				options: [],
				callback: () => this.checklist.total > 0 && this.checklist.passed === this.checklist.total,
			},
			timer_overrun: {
				type: 'boolean',
				name: 'Timer has run over',
				defaultStyle: { color: 0xffffff, bgcolor: 0xaa0000 },
				options: [{ type: 'textinput', id: 'name', label: 'Timer name', default: 'Sermon' }],
				callback: (feedback) => timerOverrun(this.timersJSON, feedback.options.name),
			},
			audio_playing: {
				type: 'boolean',
				name: 'Audio is playing',
				defaultStyle: { color: 0xffffff, bgcolor: 0x226622 },
				options: [],
				callback: () => this.statusVars.audio_playing === 'yes',
			},
			input_lost: {
				type: 'boolean',
				name: 'Live input is lost',
				defaultStyle: { color: 0xffffff, bgcolor: 0xaa0000 },
				options: [],
				callback: () => this.statusVars.input_name !== '' && this.statusVars.input_connected !== 'yes',
			},
		}
	}

	startPoll() {
		if (this.pollTimer) clearInterval(this.pollTimer)
		this.pollGeneration += 1
		const tick = () => this.tick()
		tick()
		this.pollTimer = setInterval(tick, 1000)
	}

	async getJSON(path) {
		const response = await fetch(`${this.baseURL()}${path}`)
		if (!response.ok) throw new Error(String(response.status))
		return response.json()
	}

	async tick() {
		const generation = this.pollGeneration
		if (this.pollInFlight) return
		this.pollInFlight = true
		try {
			const live = await this.getJSON('/v1/live')
			const [transport, outputs, timers, status] = await Promise.all(
				['/v1/transport', '/v1/outputs', '/v1/timers', '/v1/status'].map((path) => this.getJSON(path).catch(() => null))
			)
			const slow = this.ticks++ % CHECKLIST_EVERY === 0
			const [checklist, displays] = slow ? await Promise.all(['/v1/checklist', '/v1/displays'].map((path) => this.getJSON(path).catch(() => null))) : [undefined, undefined]
			if (generation !== this.pollGeneration) return
			if (slow) {
				this.checklist = checklistSummary(checklist)
				this.displays = displaySummary(displays)
			}
			this.liveState = parseLive(live)
			this.timersJSON = timers
			this.statusVars = allStatusVariables(status)
			this.dropped = totalDropped(outputs)
			const timerValues = timerVariables(timers)
			const timerIds = Object.keys(timerValues).join(',')
			if (timerIds !== this.timerIds) {
				this.timerIds = timerIds
				const timerDefinitions = Object.keys(timerValues).map((variableId) => ({ variableId, name: variableId.replace(/_/g, ' ') }))
				this.setVariableDefinitions([...BASE_VARIABLES, ...timerDefinitions])
			}
			this.setVariableValues({
				...variableValues(live, transport),
				dropped_frames: this.dropped,
				dropping_outputs: droppingOutputs(outputs).join(', '),
				checklist_passed: this.checklist.passed,
				checklist_total: this.checklist.total,
				checklist_failing: this.checklist.failing.join(', '),
				...previewVariables(live),
				live_text: liveText(live),
				...transportExtraVariables(transport),
				display_count: this.displays.count,
				displays: this.displays.label,
				...this.statusVars,
				...timerValues,
			})
			this.checkFeedbacks('has_program', 'layer_cleared', 'frames_dropping', 'tracks_playing', 'section_queued', 'transport_flag', 'checklist_ok', 'timer_overrun', 'audio_playing', 'input_lost')
			this.updateStatus(InstanceStatus.Ok)
		} catch {
			if (generation === this.pollGeneration) this.updateStatus(InstanceStatus.ConnectionFailure)
		} finally {
			this.pollInFlight = false
			if (generation !== this.pollGeneration) this.tick()
		}
	}

	async send(request) {
		try {
			const options = { method: request.method || 'POST', headers: { 'Content-Type': 'application/json' } }
			if (options.method !== 'GET' && options.method !== 'DELETE') options.body = JSON.stringify(request.body ?? {})
			const response = await fetch(`${this.baseURL()}${request.path}`, options)
			if (!response.ok) this.updateStatus(InstanceStatus.ConnectionFailure)
		} catch {
			this.updateStatus(InstanceStatus.ConnectionFailure)
		}
		this.startPoll()
	}
}

runEntrypoint(PresentationInstance, [])
