export function audioRequest(mode) {
	if (mode === 'stop') {
		return { method: 'POST', path: '/v1/audio/stop', body: {} };
	} else if (mode === 'bed') {
		return { method: 'POST', path: '/v1/audio/play', body: { bed: true } };
	} else {
		return { method: 'POST', path: '/v1/audio/play', body: { bed: false } };
	}
}
