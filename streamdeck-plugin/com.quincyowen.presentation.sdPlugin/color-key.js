function colorKeyRequest(message) {
	if (!message || message.event !== 'keyDown' || message.action !== 'com.quincyowen.presentation.color') {
		return null;
	}

	const settings = message.payload?.settings ?? {};
	const layer = settings.layer === 'background' ? 'background' : 'screenColor';
	const hex = settings.hex;

	if (hex === null || hex === undefined || hex.trim() === '') {
		return null;
	}

	const digits = hex.trim().replace(/^#/, '');
	if (digits.length !== 6 || !/^[0-9A-Fa-f]{6}$/.test(digits)) {
		return null;
	}

	return {
		path: `/v1/layers/${layer}/color`,
		body: { hex: `#${digits.toUpperCase()}` }
	};
}
module.exports = { colorKeyRequest }
