/** Requests the control router actually implements. See ControlServer.handle. */

export const ACTION_IDS = [
	'next',
	'previous',
	'go_slide',
	'go_item',
	'clear_words',
	'clear_background',
	'clear_logo',
	'clear_all',
	'apply_look',
	'fire_macro',
	'timer_start',
	'timer_stop',
	'timer_reset',
	'toggle_logo',
	'set_background',
	'route_output',
] as const

export type ActionId = (typeof ACTION_IDS)[number]

export interface ControlRequest {
	method: 'GET' | 'POST' | 'DELETE'
	path: string
	body?: Record<string, unknown>
}

export interface ActionOptions {
	slide: number
	item: number
	look: string
	output: string
	cue: string
	name: string
	mode: string
	seconds: number
	until: string
	media: string
	scope: string
	receiver: string
	receiverName: string
	resolution: string
	frameRate: number
}

export const DEFAULT_OPTIONS: ActionOptions = {
	slide: 0,
	item: 0,
	look: 'Audience',
	output: '',
	cue: 'blackout',
	name: 'Sermon',
	mode: 'countdown',
	seconds: 1500,
	until: '',
	media: '',
	scope: 'item',
	receiver: '',
	receiverName: '',
	resolution: '1080p',
	frameRate: 30,
}

const UUID_TEXT = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

const CUE_IDS = new Set(['clear-all', 'clear-lyrics', 'clear-lower-third', 'blackout'])

export function actionRequest(id: ActionId, raw: Partial<ActionOptions> = {}): ControlRequest {
	const options = { ...DEFAULT_OPTIONS, ...raw }
	switch (id) {
		case 'next':
			return post('/v1/next')
		case 'previous':
			return post('/v1/previous')
		case 'go_slide':
			return { method: 'POST', path: '/v1/go', body: { slide: nonNegative(options.slide) } }
		case 'go_item':
			return post(`/v1/items/${nonNegative(options.item)}/go`)
		case 'clear_words':
			return post('/v1/cues/clear-lyrics/fire')
		case 'clear_background':
			return post('/v1/layers/background/clear')
		case 'clear_logo':
			return { method: 'POST', path: '/v1/logo', body: { enabled: false } }
		case 'clear_all':
			return post('/v1/clear')
		case 'apply_look':
			return lookRequest(options)
		case 'fire_macro':
			return fireRequest(options.cue)
		case 'timer_start':
		case 'timer_reset':
			return { method: 'POST', path: '/v1/timers', body: timerBody(options) }
		case 'timer_stop':
			return { method: 'DELETE', path: `/v1/timers/${encodeSegment(timerName(options.name))}` }
		case 'toggle_logo':
			return { method: 'POST', path: '/v1/logo', body: {} }
		case 'set_background':
			return backgroundRequest(options)
		case 'route_output':
			return routeRequest(options)
		default:
			return assertNever(id)
	}
}

export function readOptions(source: Record<string, unknown> | undefined): ActionOptions {
	const value = source ?? {}
	return {
		slide: numberOption(value.slide, DEFAULT_OPTIONS.slide),
		item: numberOption(value.item, DEFAULT_OPTIONS.item),
		look: textOption(value.look, DEFAULT_OPTIONS.look),
		output: textOption(value.output, ''),
		cue: textOption(value.cue, DEFAULT_OPTIONS.cue),
		name: textOption(value.name ?? value.timerName, DEFAULT_OPTIONS.name),
		mode: textOption(value.mode, DEFAULT_OPTIONS.mode),
		seconds: numberOption(value.seconds, DEFAULT_OPTIONS.seconds),
		until: textOption(value.until, ''),
		media: textOption(value.media, ''),
		scope: textOption(value.scope, DEFAULT_OPTIONS.scope),
		receiver: textOption(value.receiver, ''),
		receiverName: textOption(value.receiverName ?? value.name, ''),
		resolution: textOption(value.resolution, DEFAULT_OPTIONS.resolution),
		frameRate: numberOption(value.frameRate, DEFAULT_OPTIONS.frameRate),
	}
}

function post(path: string): ControlRequest {
	return { method: 'POST', path, body: {} }
}

function lookRequest(options: ActionOptions): ControlRequest {
	const name = options.look.trim() || 'Audience'
	const output = options.output.trim()
	if (!output) return { method: 'POST', path: '/v1/look', body: { name } }
	return { method: 'POST', path: `/v1/outputs/${outputId(output)}/preset`, body: { name } }
}

function fireRequest(cue: string): ControlRequest {
	const id = cue.trim()
	if (!CUE_IDS.has(id)) {
		throw new Error('Cue must be clear-all, clear-lyrics, clear-lower-third, or blackout')
	}
	return post(`/v1/cues/${id}/fire`)
}

function timerBody(options: ActionOptions): Record<string, unknown> {
	const body: Record<string, unknown> = {
		name: timerName(options.name),
		mode: timerMode(options.mode),
		seconds: clampSeconds(options.seconds),
	}
	if (body.mode === 'until') {
		const until = options.until.trim()
		if (!until) throw new Error('An until timer needs an ISO date')
		body.until = until
	}
	return body
}

function backgroundRequest(options: ActionOptions): ControlRequest {
	const media = options.media.trim()
	if (!media) throw new Error('Choose a media id from the media bin')
	const scope = options.scope.trim().toLowerCase() === 'slide' ? 'slide' : 'item'
	return {
		method: 'POST',
		path: `/v1/media/${encodeSegment(media)}/background`,
		body: { scope },
	}
}

function routeRequest(options: ActionOptions): ControlRequest {
	const receiver = options.receiver.trim()
	if (!receiver) throw new Error('An AirPlay receiver id is required')
	const resolution = ['720p', '1080p', '4k'].includes(options.resolution) ? options.resolution : '1080p'
	const frameRate = options.frameRate === 60 ? 60 : 30
	return {
		method: 'POST',
		path: `/v1/outputs/${outputId(options.output)}/route`,
		body: {
			receiver,
			name: options.receiverName.trim() || 'AirPlay',
			resolution,
			frame_rate: frameRate,
		},
	}
}

function outputId(value: string): string {
	const id = value.trim()
	if (!UUID_TEXT.test(id)) throw new Error('Output must be an output id')
	return id
}

function timerName(value: string): string {
	const clean = value.trim()
	return (clean || 'Timer').slice(0, 40)
}

function timerMode(value: string): string {
	const mode = value.trim().toLowerCase()
	if (mode === 'elapsed' || mode === 'up' || mode === 'countup') return 'elapsed'
	if (mode === 'until') return 'until'
	return 'countdown'
}

function clampSeconds(value: number): number {
	if (!Number.isFinite(value) || value < 0) return 0
	return Math.min(value, 86400)
}

function nonNegative(value: number): number {
	if (!Number.isFinite(value) || value < 0) return 0
	return Math.trunc(value)
}

function encodeSegment(value: string): string {
	return encodeURIComponent(value)
}

function textOption(value: unknown, fallback: string): string {
	return typeof value === 'string' ? value : fallback
}

function numberOption(value: unknown, fallback: number): number {
	if (typeof value === 'number' && Number.isFinite(value)) return value
	if (typeof value === 'string' && value.trim() !== '' && Number.isFinite(Number(value))) return Number(value)
	return fallback
}

function assertNever(value: never): never {
	throw new Error(`Unknown action ${String(value)}`)
}
