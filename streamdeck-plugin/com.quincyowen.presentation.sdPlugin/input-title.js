function inputTitle(json) {
	if (json == null || json === undefined) {
		return '?';
	}

	const input = json.input;
	if (typeof input !== 'object' || input == null || typeof input.name !== 'string' || input.name.trim() === '') {
		return 'No input';
	}

	let name = input.name.trim();
	if (name.length > 10) {
		name = name.substring(0, 9) + '…';
	}

	return name + '\n' + (input.connected === true ? 'LIVE' : 'LOST');
}
module.exports = { inputTitle }
