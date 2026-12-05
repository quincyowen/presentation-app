import type { ControlRequest } from './actions.js'

export interface Endpoint {
	host: string
	port: number
	token: string
}

export interface ControlResult {
	status: number
	json: unknown
}

export const POLL_INTERVAL_MS = 250

/**
 * Timer values are not on /v1/events, so they are always polled.
 * A pairing token cannot be attached to the platform WebSocket, so a saved
 * token polls /v1/live at the same 4 Hz instead of opening the socket.
 */
export const POLL_NOTE =
	'GET /v1/timers is polled at 4 Hz because /v1/events only pushes live state. A pairing token also polls GET /v1/live, because the WebSocket client cannot send Authorization.'

export function normalizeEndpoint(input: { host?: unknown; port?: unknown; token?: unknown }): Endpoint {
	const hostText = typeof input.host === 'string' ? input.host.trim() : ''
	const host = hostText || '127.0.0.1'
	if (/[\s/]/.test(host)) throw new Error('Host must be a hostname or IP address')
	const portValue = typeof input.port === 'number' ? input.port : Number(input.port ?? 8742)
	if (!Number.isInteger(portValue) || portValue < 1 || portValue > 65535) {
		throw new Error('Port must be from 1 to 65535')
	}
	const token = typeof input.token === 'string' ? input.token.trim() : ''
	return { host, port: portValue, token }
}

/** Same rule as RemoteAuth.header: no header when the token is empty or contains whitespace. */
export function authorizationHeader(token: string): string | undefined {
	if (!token || /\s/.test(token)) return undefined
	return `Bearer ${token}`
}

export class ControlClient {
	constructor(
		private endpoint: Endpoint,
		private readonly fetchImpl: typeof fetch = fetch,
	) {}

	get current(): Endpoint {
		return this.endpoint
	}

	get usesToken(): boolean {
		return authorizationHeader(this.endpoint.token) !== undefined
	}

	setEndpoint(endpoint: Endpoint): void {
		this.endpoint = endpoint
	}

	eventsURL(): string {
		return `ws://${this.endpoint.host}:${this.endpoint.port}/v1/events`
	}

	async send(request: ControlRequest): Promise<ControlResult> {
		const headers: Record<string, string> = { Accept: 'application/json' }
		const authorization = authorizationHeader(this.endpoint.token)
		if (authorization) headers.Authorization = authorization
		const init: RequestInit = { method: request.method, headers }
		if (request.body !== undefined) {
			headers['Content-Type'] = 'application/json'
			init.body = JSON.stringify(request.body)
		}
		const response = await this.fetchImpl(this.url(request.path), init)
		const text = await response.text()
		let json: unknown = {}
		if (text) {
			try {
				json = JSON.parse(text) as unknown
			} catch {
				json = { error: text }
			}
		}
		return { status: response.status, json }
	}

	async getJSON(path: string): Promise<unknown> {
		const result = await this.send({ method: 'GET', path })
		if (result.status >= 400) {
			throw new Error(errorText(result) || `HTTP ${result.status}`)
		}
		return result.json
	}

	private url(path: string): string {
		return `http://${this.endpoint.host}:${this.endpoint.port}${path}`
	}
}

export function errorText(result: ControlResult): string {
	if (result.json && typeof result.json === 'object' && 'error' in result.json) {
		const error = (result.json as { error?: unknown }).error
		if (typeof error === 'string') return error
	}
	return ''
}

export async function messageText(data: unknown): Promise<string> {
	if (typeof data === 'string') return data
	if (data instanceof ArrayBuffer) return Buffer.from(data).toString('utf8')
	if (ArrayBuffer.isView(data)) return Buffer.from(data.buffer, data.byteOffset, data.byteLength).toString('utf8')
	if (typeof Blob !== 'undefined' && data instanceof Blob) return data.text()
	return ''
}
