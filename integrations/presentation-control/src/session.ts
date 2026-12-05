import { ControlClient, POLL_INTERVAL_MS, messageText, type Endpoint } from './client.js'
import {
	emptySnapshot,
	parseCatalog,
	parseLive,
	parseTimers,
	type Catalogs,
	type ShowSnapshot,
} from './state.js'

export type ShowListener = (snapshot: ShowSnapshot) => void

export class ShowSession {
	snapshot: ShowSnapshot = emptySnapshot()
	private timer: ReturnType<typeof setInterval> | null = null
	private socket: WebSocket | null = null
	private reconnect: ReturnType<typeof setTimeout> | null = null
	private stopped = true
	private liveFromSocket = false
	private catalogTick = 0
	private readonly listeners = new Set<ShowListener>()

	constructor(
		private readonly client: ControlClient,
		private readonly sockets: typeof WebSocket = WebSocket,
	) {}

	get endpoint(): Endpoint {
		return this.client.current
	}

	subscribe(listener: ShowListener): () => void {
		this.listeners.add(listener)
		return () => this.listeners.delete(listener)
	}

	start(): void {
		this.stopped = false
		if (this.timer) clearInterval(this.timer)
		this.timer = setInterval(() => {
			void this.tick()
		}, POLL_INTERVAL_MS)
		void this.tick()
		this.openSocket()
	}

	stop(): void {
		this.stopped = true
		if (this.timer) clearInterval(this.timer)
		this.timer = null
		this.closeSocket()
	}

	adoptLive(json: unknown): void {
		this.snapshot = { ...this.snapshot, live: parseLive(json), connected: true, error: '' }
		this.emit()
	}

	async tick(): Promise<void> {
		try {
			const timers = parseTimers(await this.client.getJSON('/v1/timers'))
			let live = this.snapshot.live
			if (!this.liveFromSocket || this.client.usesToken) {
				const fetched = parseLive(await this.client.getJSON('/v1/live'))
				live = this.liveFromSocket ? this.snapshot.live : fetched
			}
			this.catalogTick += 1
			let catalogs = this.snapshot.catalogs
			if (this.catalogTick === 1 || this.catalogTick % 8 === 0) {
				catalogs = await this.loadCatalogs()
			}
			if (this.liveFromSocket && !this.client.usesToken) live = this.snapshot.live
			this.snapshot = { connected: true, error: '', live, timers, catalogs }
			this.emit()
		} catch (error) {
			this.liveFromSocket = false
			this.snapshot = {
				...this.snapshot,
				connected: false,
				error: error instanceof Error ? error.message : 'Not connected',
			}
			this.emit()
		}
	}

	private async loadCatalogs(): Promise<Catalogs> {
		const [presets, cues, media, outputs] = await Promise.all([
			this.tryCatalog('/v1/presets', 'presets'),
			this.tryCatalog('/v1/cues', 'cues'),
			this.tryCatalog('/v1/media', 'media'),
			this.tryCatalog('/v1/outputs', 'outputs'),
		])
		return { presets, cues, media, outputs }
	}

	private async tryCatalog(path: string, key: string) {
		try {
			return parseCatalog(await this.client.getJSON(path), key)
		} catch {
			return this.snapshot.catalogs[key as keyof Catalogs]
		}
	}

	private openSocket(): void {
		this.closeSocket()
		if (this.stopped || this.client.usesToken || typeof this.sockets !== 'function') return
		let socket: WebSocket
		try {
			socket = new this.sockets(this.client.eventsURL())
		} catch {
			return
		}
		this.socket = socket
		socket.addEventListener('message', (event) => {
			void this.onSocketMessage(event.data)
		})
		socket.addEventListener('close', () => {
			if (this.socket !== socket) return
			this.socket = null
			this.liveFromSocket = false
			if (!this.stopped && !this.client.usesToken) {
				this.reconnect = setTimeout(() => this.openSocket(), 1000)
			}
		})
	}

	private async onSocketMessage(data: unknown): Promise<void> {
		const text = await messageText(data)
		if (!text) return
		try {
			const live = parseLive(JSON.parse(text) as unknown)
			this.liveFromSocket = true
			this.snapshot = { ...this.snapshot, connected: true, error: '', live }
			this.emit()
		} catch {
			this.liveFromSocket = false
		}
	}

	private closeSocket(): void {
		if (this.reconnect) clearTimeout(this.reconnect)
		this.reconnect = null
		this.liveFromSocket = false
		const socket = this.socket
		this.socket = null
		socket?.close()
	}

	private emit(): void {
		for (const listener of this.listeners) listener(this.snapshot)
	}
}
