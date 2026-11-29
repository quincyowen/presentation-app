import { InstanceBase, InstanceStatus, runEntrypoint } from '@companion-module/base'
import { liveInputRequest } from './live-input.js'
import { buildPresets } from './presets.js'

const actions = {
	next: { name: 'Next slide', path: '/v1/next' },
	previous: { name: 'Previous slide', path: '/v1/previous' },
	clear_all: { name: 'Clear all', path: '/v1/clear' },
	clear_to_logo: { name: 'Clear to logo', path: '/v1/clear-to-logo' },
	transport_play: { name: 'Play tracks', path: '/v1/transport/play' },
	transport_stop: { name: 'Stop tracks', path: '/v1/transport/stop' },
	transport_fade: { name: 'Fade out tracks', path: '/v1/transport/fade' },
}

class PresentationInstance extends InstanceBase {
	constructor(internal) {
		super(internal)
		this.config = { host: '127.0.0.1', port: 8742 }
		this.pollTimer = null
		this.pollGeneration = 0
		this.pollInFlight = false
	}

	async init(config) {
		this.config = { ...this.config, ...config }
		this.updateStatus(InstanceStatus.Connecting)
		this.setActionDefinitions(this.actionDefinitions())
		this.setFeedbackDefinitions(this.feedbackDefinitions())
		this.setPresetDefinitions(buildPresets())
		this.setVariableDefinitions([
			{ variableId: 'live_title', name: 'Program title' },
			{ variableId: 'live_section', name: 'Program section' },
			{ variableId: 'live_index', name: 'Program slide index' },
			{ variableId: 'slide_count', name: 'Slide count' },
			{ variableId: 'track_section', name: 'Track section' },
			{ variableId: 'track_queued', name: 'Queued section' },
			{ variableId: 'track_playing', name: 'Tracks playing' },
		])
		this.startPoll()
	}

	async destroy() {
		if (this.pollTimer) clearInterval(this.pollTimer)
	}

	async configUpdated(config) {
		this.config = { ...this.config, ...config }
		this.startPoll()
	}

	getConfigFields() {
		return [
			{ type: 'textinput', id: 'host', label: 'Host', default: '127.0.0.1', width: 8 },
			{ type: 'number', id: 'port', label: 'Port', default: 8742, min: 1, max: 65535, width: 4 },
		]
	}

	baseURL() {
		return `http://${this.config.host}:${this.config.port}`
	}

	actionDefinitions() {
		const definitions = {}
		for (const [id, action] of Object.entries(actions)) {
			definitions[id] = {
				name: action.name,
				options: [],
				callback: async () => this.post(action.path, {}),
			}
		}
		definitions.go_to_slide = {
			name: 'Go to slide',
			options: [{ type: 'number', id: 'slide', label: 'Slide index', default: 0, min: 0, max: 999 }],
			callback: async (event) => this.post('/v1/go', { slide: Number(event.options.slide || 0) }),
		}
		definitions.go_to_item = {
			name: 'Go to plan item',
			options: [{ type: 'number', id: 'item', label: 'Item index', default: 0, min: 0, max: 999 }],
			callback: async (event) => this.post(`/v1/items/${Number(event.options.item || 0)}/go`, {}),
		}
		definitions.clear_layer = {
			name: 'Clear layer',
			options: [
				{
					type: 'dropdown',
					id: 'layer',
					label: 'Layer',
					default: 'slide',
					choices: ['screenColor', 'background', 'liveInput', 'slide', 'announcements', 'overlay', 'lowerThird', 'messages', 'mask', 'audio'].map((id) => ({ id, label: id })),
				},
			],
			callback: async (event) => {
				const allowed = ['screenColor', 'background', 'liveInput', 'slide', 'announcements', 'overlay', 'lowerThird', 'messages', 'mask', 'audio']
				const layer = String(event.options.layer || '')
				if (!allowed.includes(layer)) return
				await this.post(`/v1/layers/${layer}/clear`, {})
			},
		}
		definitions.pick_look = {
			name: 'Pick Look',
			options: [{ type: 'textinput', id: 'name', label: 'Preset name', default: 'Audience' }],
			callback: async (event) => this.post('/v1/look', { name: event.options.name || 'Audience' }),
		}
		definitions.transport_jump = {
			name: 'Jump to section',
			options: [
				{ type: 'textinput', id: 'section', label: 'Section', default: 'Chorus' },
				{ type: 'checkbox', id: 'immediate', label: 'Jump now', default: false },
			],
			callback: async (event) => this.post('/v1/transport/jump', { section: event.options.section || '', immediate: Boolean(event.options.immediate) }),
		}
		definitions.transport_loop = {
			name: 'Loop section',
			options: [{ type: 'checkbox', id: 'enabled', label: 'Loop', default: true }],
			callback: async (event) => this.post('/v1/transport/loop', { enabled: event.options.enabled !== false }),
		}
		definitions.transport_vamp = {
			name: 'Vamp section',
			options: [{ type: 'checkbox', id: 'enabled', label: 'Hold', default: true }],
			callback: async (event) => this.post('/v1/transport/vamp', { enabled: event.options.enabled !== false }),
		}
		definitions.live_input = {
			name: 'Live input: NDI address',
			options: [
				{ type: 'textinput', id: 'address', label: 'Address (IP or IP:port)', default: '' },
				{
					type: 'dropdown',
					id: 'bandwidth',
					label: 'Quality',
					default: 'full',
					choices: [
						{ id: 'full', label: 'Full' },
						{ id: 'low', label: 'Low (preview)' },
					],
				},
			],
			callback: async (event) => {
				let request
				try {
					request = liveInputRequest({ address: event.options.address, bandwidth: event.options.bandwidth })
				} catch (error) {
					this.log('warn', error.message)
					return
				}
				await this.post(request.path, request.body)
			},
		}
		definitions.show_scripture = {
			name: 'Show scripture',
			options: [{ type: 'textinput', id: 'reference', label: 'Reference', default: 'jn 3 16-18' }],
			callback: async (event) => this.post('/v1/scripture', { reference: event.options.reference || '' }),
		}
		return definitions
	}

	feedbackDefinitions() {
		return {
			has_program: {
				type: 'boolean',
				name: 'Program has a title',
				defaultStyle: { color: 0xffffff, bgcolor: 0x226622 },
				options: [],
				callback: () => Boolean(this.getVariableValue('live_title')),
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
		}
	}

	startPoll() {
		if (this.pollTimer) clearInterval(this.pollTimer)
		this.pollGeneration += 1
		const tick = () => this.tick()
		tick()
		this.pollTimer = setInterval(tick, 1000)
	}

	async tick() {
		const generation = this.pollGeneration
		if (this.pollInFlight) return
		this.pollInFlight = true
		try {
			const response = await fetch(`${this.baseURL()}/v1/live`)
			const transportResponse = await fetch(`${this.baseURL()}/v1/transport`)
			if (!response.ok) throw new Error(String(response.status))
			const live = await response.json()
			const transport = transportResponse.ok ? await transportResponse.json() : {}
			if (generation !== this.pollGeneration) return
			this.setVariableValues({
				live_title: live.live?.title || '',
				live_section: live.live?.section || '',
				live_index: live.liveIndex ?? 0,
				slide_count: live.slideCount ?? 0,
				track_section: transport.section || '',
				track_queued: transport.queued || '',
				track_playing: transport.playing ? 'yes' : 'no',
			})
			this.checkFeedbacks('has_program', 'tracks_playing', 'section_queued')
			this.updateStatus(InstanceStatus.Ok)
		} catch {
			if (generation === this.pollGeneration) this.updateStatus(InstanceStatus.ConnectionFailure)
		} finally {
			this.pollInFlight = false
			if (generation !== this.pollGeneration) this.tick()
		}
	}

	async post(path, body) {
		try {
			const response = await fetch(`${this.baseURL()}${path}`, {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify(body ?? {}),
			})
			if (!response.ok) this.updateStatus(InstanceStatus.ConnectionFailure)
		} catch {
			this.updateStatus(InstanceStatus.ConnectionFailure)
		}
		this.startPoll()
	}
}

runEntrypoint(PresentationInstance, [])
