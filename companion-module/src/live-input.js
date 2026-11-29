export function normalizeBandwidth(value) {
	const str = String(value || '').trim().toLowerCase();
	return str === 'low' || str === 'lowest' ? 'lowest' : 'highest';
}

export function liveInputRequest(options = {}) {
	const address = String(options.address || '').trim();
	if (!address) {
		throw new Error('NDI address is required');
	}
	return {
		method: 'POST',
		path: '/v1/inputs/live',
		body: {
		    kind: 'ndi',
		    address: address,
		    bandwidth: normalizeBandwidth(options.bandwidth)
		}
	};
}
