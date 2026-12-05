function clean(value) {
	return String(value ?? '').trim()
}

export function listMedia(options = {}) {
	const params = new URLSearchParams()
	const query = clean(options.query)
	const kind = clean(options.kind || 'all').toLowerCase()
	if (query) params.set('q', query)
	if (kind && kind !== 'all') {
		if (!['image', 'video', 'audio'].includes(kind)) throw new Error('kind must be image, video, or audio')
		params.set('kind', kind)
	}
	const queryString = params.toString()
	return { method: 'GET', path: '/v1/media' + (queryString ? `?${queryString}` : '') }
}

export function importMedia(path, role = 'media') {
	const trimmed = clean(path)
	if (!trimmed) throw new Error('Path is required')
	const use = clean(role) || 'media'
	if (use !== 'media' && use !== 'logo') throw new Error('role must be media or logo')
	return { method: 'POST', path: '/v1/media/import', body: { paths: [trimmed], role: use } }
}

export function setBackground(options = {}) {
	const id = clean(options.id)
	if (!id) throw new Error('Media id is required')
	const body = { id }
	const slide = clean(options.slide)
	if (slide) body.slide = slide
	else body.item = Number.isFinite(Number(options.item)) ? Number(options.item) : 0
	return { method: 'POST', path: '/v1/media/background', body }
}

export function toggleLogo() {
	return { method: 'POST', path: '/v1/logo/toggle', body: {} }
}
