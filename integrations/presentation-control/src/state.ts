/** Live and timer payloads from Engine.apiLive and Engine.timerJSON. */

export interface SlideView {
	title: string
	item: number
	text: string
}

export interface LiveSnapshot {
	liveIndex: number
	previewIndex: number
	slideCount: number
	itemIndex: number
	logo: boolean
	cleared: string[]
	service: string
	current: SlideView
	next: SlideView
}

export interface TimerRow {
	name: string
	mode: string
	text: string
	overrun: boolean
}

export interface CatalogEntry {
	id: string
	name: string
}

export interface Catalogs {
	presets: CatalogEntry[]
	cues: CatalogEntry[]
	media: CatalogEntry[]
	outputs: CatalogEntry[]
}

export interface ShowSnapshot {
	connected: boolean
	error: string
	live: LiveSnapshot
	timers: TimerRow[]
	catalogs: Catalogs
}

export const LAYERS = [
	'screenColor',
	'background',
	'liveInput',
	'slide',
	'announcements',
	'overlay',
	'lowerThird',
	'messages',
	'mask',
	'audio',
	'logo',
] as const

export function emptyLive(): LiveSnapshot {
	return {
		liveIndex: 0,
		previewIndex: 0,
		slideCount: 0,
		itemIndex: -1,
		logo: false,
		cleared: [],
		service: '',
		current: { title: '', item: -1, text: '' },
		next: { title: '', item: -1, text: '' },
	}
}

export function emptyCatalogs(): Catalogs {
	return { presets: [], cues: [], media: [], outputs: [] }
}

export function emptySnapshot(): ShowSnapshot {
	return { connected: false, error: '', live: emptyLive(), timers: [], catalogs: emptyCatalogs() }
}

export function isLivePayload(json: unknown): boolean {
	return !!json && typeof json === 'object' && !Array.isArray(json) && 'liveIndex' in json
}

export function parseLive(json: unknown): LiveSnapshot {
	const root = objectOf(json)
	const current = slideOf(root.live)
	const next = slideOf(root.preview)
	const itemIndex = numberOf(root.itemIndex, current.item)
	return {
		liveIndex: numberOf(root.liveIndex, 0),
		previewIndex: numberOf(root.previewIndex, 0),
		slideCount: numberOf(root.slideCount, 0),
		itemIndex,
		logo: root.logo === true,
		cleared: stringList(root.cleared),
		service: stringOf(root.service),
		current,
		next,
	}
}

export function parseTimers(json: unknown): TimerRow[] {
	const root = objectOf(json)
	const rows = Array.isArray(root.timers) ? root.timers : Array.isArray(json) ? json : []
	const timers: TimerRow[] = []
	for (const row of rows) {
		const record = objectOf(row)
		const name = stringOf(record.name).trim()
		if (!name) continue
		timers.push({
			name,
			mode: stringOf(record.mode),
			text: stringOf(record.text),
			overrun: record.overrun === true,
		})
	}
	return timers
}

export function parseCatalog(json: unknown, key: string): CatalogEntry[] {
	const root = objectOf(json)
	const rows = Array.isArray(root[key]) ? root[key] : []
	const entries: CatalogEntry[] = []
	for (const row of rows) {
		const record = objectOf(row)
		const id = stringOf(record.id).trim()
		if (!id) continue
		entries.push({ id, name: stringOf(record.name).trim() || id })
	}
	return entries
}

export function layerActive(live: LiveSnapshot, layer: string): boolean {
	if (layer === 'logo') return live.logo
	return !live.cleared.includes(layer)
}

export function itemLive(live: LiveSnapshot, item: number): boolean {
	return item >= 0 && live.itemIndex === item
}

export function timerOverrun(timers: TimerRow[], name: string): boolean {
	const wanted = name.trim().toLowerCase()
	if (!wanted) return timers.some((timer) => timer.overrun)
	return timers.some((timer) => timer.name.toLowerCase() === wanted && timer.overrun)
}

export function variableValues(live: LiveSnapshot, timers: TimerRow[]): Record<string, string> {
	const values: Record<string, string> = {
		current_slide: live.current.text,
		next_slide: live.next.text,
		item_title: live.current.title,
		timer: timers.map((timer) => `${timer.name} ${timer.text}`).join(' · '),
	}
	for (const timer of timers) {
		values[`timer_${sanitize(timer.name)}`] = timer.text
	}
	return values
}

export function slideTitle(live: LiveSnapshot): string {
	const text = live.current.text.replace(/\s+/g, ' ').trim()
	if (text) return clip(text, 48)
	return clip(live.current.title.trim() || '—', 48)
}

export function timerTitle(timers: TimerRow[], name: string): string {
	const wanted = name.trim().toLowerCase()
	const row = wanted
		? timers.find((timer) => timer.name.toLowerCase() === wanted)
		: timers[0]
	if (!row) return wanted ? `${name.trim()}\n—` : '—'
	return `${row.name}\n${row.text || '—'}`
}

function slideOf(value: unknown): SlideView {
	const record = objectOf(value)
	const lines = Array.isArray(record.lines) ? record.lines.filter((line): line is string => typeof line === 'string') : []
	const title = stringOf(record.title)
	return {
		title,
		item: numberOf(record.item, -1),
		text: lines.join('\n') || title,
	}
}

function objectOf(value: unknown): Record<string, unknown> {
	if (value && typeof value === 'object' && !Array.isArray(value)) return value as Record<string, unknown>
	return {}
}

function stringOf(value: unknown): string {
	return typeof value === 'string' ? value : ''
}

function stringList(value: unknown): string[] {
	if (!Array.isArray(value)) return []
	return value.filter((entry): entry is string => typeof entry === 'string')
}

function numberOf(value: unknown, fallback: number): number {
	if (typeof value === 'number' && Number.isFinite(value)) return value
	if (typeof value === 'string' && value.trim() !== '' && Number.isFinite(Number(value))) return Number(value)
	return fallback
}

function sanitize(name: string): string {
	const clean = name.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '')
	return clean || 'timer'
}

function clip(text: string, length: number): string {
	if (text.length <= length) return text
	return `${text.slice(0, length - 1)}…`
}
