export function lookRequest(name) {
	name = String(name ?? '').trim() || 'Audience';
	return { method: 'POST', path: '/v1/look', body: { name } };
}
export function propRequest(name) {
	name = String(name ?? '').trim();
	return name ? { method: 'POST', path: '/v1/props', body: { name } } : null;
}
