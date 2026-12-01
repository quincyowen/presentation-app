function itemStepKeyRequest(message) {
	if (typeof message === 'object' && message !== null && message.event === 'keyDown' && message.action === 'com.quincyowen.presentation.itemstep') {
		const direction = message.payload?.settings?.direction;
		if (direction === 'previous') {
			return { path: '/v1/items/previous', body: {} };
		} else {
			return { path: '/v1/items/next', body: {} };
		}
	}
	return null;
}
module.exports = { itemStepKeyRequest }
