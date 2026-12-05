import { readOptions, slideTitle, timerTitle, type ShowSnapshot } from 'presentation-control'
import type { TitleRole } from './keys.js'

interface TrackedKey {
	setTitle: (title?: string) => Promise<void>
	role: TitleRole
	settings: Record<string, unknown>
}

const shown = new Map<string, TrackedKey>()
let latest: ShowSnapshot | undefined

export function remember(
	id: string,
	setTitle: ((title?: string) => Promise<void>) | undefined,
	role: TitleRole,
	settings: Record<string, unknown>,
): void {
	if (role === 'none' || !setTitle) return
	const entry = { setTitle, role, settings }
	shown.set(id, entry)
	if (latest) void paintOne(entry, latest)
}

export function forget(id: string): void {
	shown.delete(id)
}

export function paint(snapshot: ShowSnapshot): void {
	latest = snapshot
	for (const entry of shown.values()) void paintOne(entry, snapshot)
}

export function titleFor(role: TitleRole, settings: Record<string, unknown>, snapshot: ShowSnapshot): string {
	if (role === 'timer') return timerTitle(snapshot.timers, readOptions(settings).name)
	return slideTitle(snapshot.live)
}

function paintOne(entry: TrackedKey, snapshot: ShowSnapshot): void {
	void entry.setTitle(titleFor(entry.role, entry.settings, snapshot))
}
