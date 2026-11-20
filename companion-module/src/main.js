import { InstanceBase, InstanceStatus, runEntrypoint } from '@companion-module/base'

const actions = {
	next: { name: 'Next slide', path: '/v1/next' },
	previous: { name: 'Previous slide', path: '/v1/previous' },
	clear_all: { name: 'Clear all', path: '/v1/clear' },
}

class PresentationInstance extends InstanceBase {
	constructor(internal) {
		super(internal)
		this.config = { host: '127.0.0.1', port: 8742 }
		this.pollTimer = null
	}

	async init(config) {
		this.config = { ...this.config, ...config }
		this.updateStatus(InstanceStatus.Connecting)
		this.setActionDefinitions(this.actionDefinitions())
		this.setFeedbackDefinitions(this.feedbackDefinitions())
		this.setVariableDefinitions([
			{ variableId: 'live_title', name: 'Program title' },
			{ variableId: 'live_section', name: 'Program section' },
			{ variableId: 'live_index', name: 'Program slide index' },
			{ variableId: 'slide_count', name: 'Slide count' },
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
			callback: async (event) => this.post(`/v1/layers/${event.options.layer}/clear`, {}),
		}
		definitions.pick_look = {
			name: 'Pick Look',
			options: [{ type: 'textinput', id: 'name', label: 'Preset name', default: 'Audience' }],
			callback: async (event) => this.post('/v1/look', { name: event.options.name || 'Audience' }),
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
		}
	}

	startPoll() {
		if (this.pollTimer) clearInterval(this.pollTimer)
		const tick = async () => {
			try {
				const response = await fetch(`${this.baseURL()}/v1/live`)
				if (!response.ok) throw new Error(String(response.status))
				const live = await response.json()
				this.setVariableValues({
					live_title: live.live?.title || '',
					live_section: live.live?.section || '',
					live_index: live.liveIndex ?? 0,
					slide_count: live.slideCount ?? 0,
				})
				this.checkFeedbacks('has_program')
				this.updateStatus(InstanceStatus.Ok)
			} catch {
				this.updateStatus(InstanceStatus.ConnectionFailure)
			}
		}
		tick()
		this.pollTimer = setInterval(tick, 1000)
	}

	async post(path, body) {
		await fetch(`${this.baseURL()}${path}`, {
			method: 'POST',
			headers: { 'Content-Type': 'application/json' },
			body: JSON.stringify(body ?? {}),
		})
		this.startPoll()
	}
}

runEntrypoint(PresentationInstance, [])
