function itemKeyRequest(message) {
	if (message === null || typeof message !== 'object' || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.item') {
		return null;
	}

	const item = message.payload?.settings?.item;
	if (item === null || item === undefined || item === '') {
		return null;
	}

	const n = Number(item);
	if (!Number.isInteger(n) || n < 0) {
		return null;
	}

	return { path: `/v1/items/${n}/go`, body: {} };
}
module.exports = { itemKeyRequest }
