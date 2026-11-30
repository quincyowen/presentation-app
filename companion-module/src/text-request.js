export function layerTextRequest(layer, text) {
	const validLayers = ['announcements', 'overlay', 'messages'];
	if (!validLayers.includes(layer)) {
		return null;
	}
	text = String(text ?? '');
	return {
		method: 'POST',
		path: `/v1/layers/${layer}/text`,
		body: { text }
	};
}
