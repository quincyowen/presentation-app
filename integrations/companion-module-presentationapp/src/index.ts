import {
	InstanceBase,
	InstanceStatus,
	combineRgb,
	type CompanionActionDefinitions,
	type CompanionActionEvent,
	type CompanionFeedbackDefinitions,
	type CompanionPresetDefinitions,
	type InstanceTypes,
	type SomeCompanionConfigField,
} from '@companion-module/base'
import {
	ACTION_IDS,
	ControlClient,
	POLL_NOTE,
	ShowSession,
	actionRequest,
	errorText,
	isLivePayload,
	itemLive,
	layerActive,
	normalizeEndpoint,
	readOptions,
	timerOverrun,
	variableValues,
	type ActionId,
	type ShowSnapshot,
} from 'presentation-control'
import { PAGE_PRESETS, PRESETS } from './presets.js'

interface Config {
	host: string
	port: number
	token?: string
}

interface Secrets {
	token?: string
}

interface Variables {
	[variableId: string]: string | undefined
	current_slide: string
	next_slide: string
	item_title: string
	timer: string
}

type Manifest = InstanceTypes & {
	config: Config
	secrets: Secrets
	variables: Variables
}

const LAYERS = [
	{ id: 'screenColor', label: 'Screen color' },
	{ id: 'background', label: 'Background' },
	{ id: 'liveInput', label: 'Live input' },
	{ id: 'slide', label: 'Slide' },
	{ id: 'announcements', label: 'Announcements' },
	{ id: 'overlay', label: 'Overlay' },
	{ id: 'lowerThird', label: 'Lower third' },
	{ id: 'messages', label: 'Messages' },
	{ id: 'mask', label: 'Mask' },
	{ id: 'audio', label: 'Audio' },
	{ id: 'logo', label: 'Logo' },
]

const CUES = [
	{ id: 'clear-all', label: 'Clear all' },
	{ id: 'clear-lyrics', label: 'Clear lyrics' },
	{ id: 'clear-lower-third', label: 'Clear lower third' },
	{ id: 'blackout', label: 'Blackout' },
]

export const upgradeScripts = []

export default class PresentationInstance extends InstanceBase<Manifest> {
	static upgradeScripts = upgradeScripts

	private client = new ControlClient(normalizeEndpoint({}))
	private session = new ShowSession(this.client)
	private status: InstanceStatus = InstanceStatus.Disconnected
	private statusMessage = ''
	#unsubscribe: (() => void) | undefined

	async init(config: Config, _isFirstInit: boolean, secrets: Secrets): Promise<void> {
		this.applyConfig(config, secrets)
		this.setActionDefinitions(this.actions())
		this.setFeedbackDefinitions(this.feedbacks())
		this.publishPresets()
		this.publishVariables(this.session.snapshot)
		this.#unsubscribe = this.session.subscribe((snapshot) => this.onSnapshot(snapshot))
		this.updateStatus(InstanceStatus.Connecting)
		this.session.start()
	}

	async destroy(): Promise<void> {
		this.#unsubscribe?.()
		this.session.stop()
	}

	async configUpdated(config: Config, secrets: Secrets): Promise<void> {
		this.applyConfig(config, secrets)
		this.session.stop()
		this.session = new ShowSession(this.client)
		this.#unsubscribe?.()
		this.#unsubscribe = this.session.subscribe((snapshot) => this.onSnapshot(snapshot))
		this.updateStatus(InstanceStatus.Connecting)
		this.session.start()
	}

	getConfigFields(): SomeCompanionConfigField[] {
		return [
			{
				id: 'host',
				type: 'textinput',
				label: 'Host',
				width: 8,
				default: '127.0.0.1',
			},
			{
				id: 'port',
				type: 'number',
				label: 'Port',
				width: 4,
				default: 8742,
				min: 1,
				max: 65535,
				step: 1,
			},
			{
				id: 'token',
				type: 'secret-text',
				label: 'Pairing token',
				width: 12,
				tooltip: 'Optional. Sent as Authorization: Bearer on HTTP calls. Leave blank on a trusted local machine.',
			},
			{
				id: 'poll-note',
				type: 'static-text',
				label: 'Updates',
				width: 12,
				value: POLL_NOTE,
			},
		]
	}

	private applyConfig(config: Config, secrets: Secrets | undefined): void {
		const token = (secrets?.token || config.token || '').trim()
		try {
			this.client.setEndpoint(normalizeEndpoint({ host: config.host, port: config.port, token }))
		} catch (error) {
			this.updateStatus(InstanceStatus.BadConfig, error instanceof Error ? error.message : 'Bad config')
		}
	}

	private actions(): CompanionActionDefinitions {
		const run = async (event: CompanionActionEvent): Promise<void> => {
			const id = event.actionId as ActionId
			if (!ACTION_IDS.includes(id)) return
			try {
				const request = actionRequest(id, readOptions(event.options))
				const result = await this.client.send(request)
				if (result.status >= 400) {
					this.log('warn', errorText(result) || `HTTP ${result.status} ${request.method} ${request.path}`)
					return
				}
				if (isLivePayload(result.json)) this.session.adoptLive(result.json)
			} catch (error) {
				this.log('error', error instanceof Error ? error.message : 'Request failed')
			}
		}
		const definitions: CompanionActionDefinitions = {
			next: { name: 'Next slide', options: [], callback: run },
			previous: { name: 'Previous slide', options: [], callback: run },
			go_slide: {
				name: 'Go to slide',
				options: [numberField('slide', 'Slide index (first slide is 0)', 0, 0, 999)],
				callback: run,
			},
			go_item: {
				name: 'Go to item',
				options: [numberField('item', 'Plan item index (first item is 0)', 0, 0, 999)],
				callback: run,
			},
			clear_words: { name: 'Clear words', description: 'Clears the slide and the lower third.', options: [], callback: run },
			clear_background: { name: 'Clear background', options: [], callback: run },
			clear_logo: { name: 'Clear logo', options: [], callback: run },
			clear_all: { name: 'Clear all', options: [], callback: run },
			apply_look: {
				name: 'Apply Look',
				description: 'Leave output blank to change the program output. Set an output id to change that output only.',
				options: [
					{ id: 'look', type: 'textinput', label: 'Look', default: 'Audience', tooltip: 'Audience, Lower third, Full mix, or Lobby' },
					{ id: 'output', type: 'textinput', label: 'Output id', default: '' },
				],
				callback: run,
			},
			fire_macro: {
				name: 'Fire macro',
				options: [{ id: 'cue', type: 'dropdown', label: 'Macro', default: 'blackout', choices: CUES }],
				callback: run,
			},
			timer_start: { name: 'Start timer', options: timerFields(), callback: run },
			timer_stop: {
				name: 'Stop timer',
				description: 'Removes the timer. The API has no pause that keeps the remaining time.',
				options: [{ id: 'name', type: 'textinput', label: 'Name', default: 'Sermon' }],
				callback: run,
			},
			timer_reset: {
				name: 'Reset timer',
				description: 'Starts the timer again from the length on this button.',
				options: timerFields(),
				callback: run,
			},
			toggle_logo: { name: 'Toggle logo', options: [], callback: run },
			set_background: {
				name: 'Set background from media bin',
				options: [
					{ id: 'media', type: 'textinput', label: 'Media id', default: '' },
					{
						id: 'scope',
						type: 'dropdown',
						label: 'Apply to',
						default: 'item',
						choices: [
							{ id: 'item', label: 'Live item' },
							{ id: 'slide', label: 'Live slide only' },
						],
					},
				],
				callback: run,
			},
			route_output: {
				name: 'Route output',
				description: 'Assign an AirPlay receiver to an output.',
				options: [
					{ id: 'output', type: 'textinput', label: 'Output id', default: '' },
					{ id: 'receiver', type: 'textinput', label: 'Receiver id', default: '' },
					{ id: 'receiverName', type: 'textinput', label: 'Display name', default: 'AirPlay' },
					{
						id: 'resolution',
						type: 'dropdown',
						label: 'Resolution',
						default: '1080p',
						choices: [
							{ id: '720p', label: '720p' },
							{ id: '1080p', label: '1080p' },
							{ id: '4k', label: '4K' },
						],
					},
					{
						id: 'frameRate',
						type: 'dropdown',
						label: 'Frame rate',
						default: 30,
						choices: [
							{ id: 30, label: '30' },
							{ id: 60, label: '60' },
						],
					},
				],
				callback: run,
			},
		}
		return definitions
	}

	private feedbacks(): CompanionFeedbackDefinitions {
		const live = () => this.session.snapshot.live
		const timers = () => this.session.snapshot.timers
		return {
			layer_active: {
				type: 'boolean',
				name: 'Layer active',
				defaultStyle: { bgcolor: combineRgb(29, 107, 58), color: combineRgb(255, 255, 255) },
				options: [{ id: 'layer', type: 'dropdown', label: 'Layer', default: 'slide', choices: LAYERS }],
				callback: (feedback) => layerActive(live(), String(feedback.options.layer ?? 'slide')),
			},
			item_live: {
				type: 'boolean',
				name: 'Item live',
				defaultStyle: { bgcolor: combineRgb(29, 78, 137), color: combineRgb(255, 255, 255) },
				options: [numberField('item', 'Plan item index', 0, 0, 999)],
				callback: (feedback) => itemLive(live(), Number(feedback.options.item ?? 0)),
			},
			timer_overrun: {
				type: 'boolean',
				name: 'Timer overrun',
				description: 'Blank name matches any timer that has overrun.',
				defaultStyle: { bgcolor: combineRgb(140, 29, 29), color: combineRgb(255, 255, 255) },
				options: [{ id: 'name', type: 'textinput', label: 'Timer name', default: '' }],
				callback: (feedback) => timerOverrun(timers(), String(feedback.options.name ?? '')),
			},
			connection_state: {
				type: 'boolean',
				name: 'Connected',
				defaultStyle: { bgcolor: combineRgb(29, 107, 58), color: combineRgb(255, 255, 255) },
				options: [],
				callback: () => this.session.snapshot.connected,
			},
		}
	}

	private publishPresets(): void {
		const presets: CompanionPresetDefinitions<Manifest> = {}
		for (const preset of PRESETS) {
			presets[preset.id] = {
				type: 'simple',
				name: preset.name,
				notes: preset.notes,
				style: {
					text: preset.text,
					size: '18',
					color: preset.color,
					bgcolor: preset.bgcolor,
				},
				steps: [
					{
						down: [{ actionId: preset.actionId, options: preset.options }],
						up: [],
					},
				],
				feedbacks: preset.feedbackId
					? [
							{
								feedbackId: preset.feedbackId,
								options: preset.feedbackOptions ?? {},
								style: { bgcolor: preset.feedbackColor ?? combineRgb(29, 107, 58), color: combineRgb(255, 255, 255) },
							},
						]
					: [],
			}
		}
		this.setPresetDefinitions(
			[
				{
					id: 'stream-deck-page',
					name: '15-key Stream Deck page',
					description: 'Place these left to right, top to bottom, five columns by three rows.',
					definitions: PAGE_PRESETS.map((preset) => preset.id),
				},
				{
					id: 'routing',
					name: 'Routing',
					definitions: ['route'],
				},
			],
			presets,
		)
	}

	private publishVariables(snapshot: ShowSnapshot): void {
		const values = variableValues(snapshot.live, snapshot.timers)
		const definitions: {
			current_slide: { name: string }
			next_slide: { name: string }
			item_title: { name: string }
			timer: { name: string }
			[variableId: string]: { name: string }
		} = {
			current_slide: { name: 'Current slide text' },
			next_slide: { name: 'Next slide text' },
			item_title: { name: 'Item title' },
			timer: { name: 'Timer values' },
		}
		for (const timer of snapshot.timers) {
			const id = `timer_${timer.name.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '') || 'timer'}`
			definitions[id] = { name: `${timer.name} timer` }
		}
		this.setVariableDefinitions(definitions)
		this.setVariableValues(values)
	}

	private onSnapshot(snapshot: ShowSnapshot): void {
		this.publishVariables(snapshot)
		this.checkFeedbacks('layer_active', 'item_live', 'timer_overrun', 'connection_state')
		const next = snapshot.connected ? InstanceStatus.Ok : InstanceStatus.ConnectionFailure
		const message = snapshot.connected ? '' : snapshot.error
		if (next !== this.status || message !== this.statusMessage) {
			this.status = next
			this.statusMessage = message
			this.updateStatus(next, message || null)
		}
	}
}

function numberField(id: string, label: string, fallback: number, min: number, max: number) {
	return { id, type: 'number' as const, label, default: fallback, min, max, step: 1 }
}

function timerFields() {
	return [
		{ id: 'name', type: 'textinput' as const, label: 'Name', default: 'Sermon' },
		{
			id: 'mode',
			type: 'dropdown' as const,
			label: 'Mode',
			default: 'countdown',
			choices: [
				{ id: 'countdown', label: 'Countdown' },
				{ id: 'elapsed', label: 'Elapsed' },
				{ id: 'until', label: 'Until a time' },
			],
		},
		{ id: 'seconds', type: 'number' as const, label: 'Seconds', default: 1500, min: 0, max: 86400, step: 1 },
		{ id: 'until', type: 'textinput' as const, label: 'Until (ISO, for until mode)', default: '' },
	]
}
