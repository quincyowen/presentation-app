export function itemStepRequest(direction) {
	if (direction === 'previous') {
		return { method: 'POST', path: '/v1/items/previous', body: {} };
	} else {
		return { method: 'POST', path: '/v1/items/next', body: {} };
	}
}
