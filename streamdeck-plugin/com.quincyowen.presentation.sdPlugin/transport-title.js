function transportTitle(json) {
	if (json === null || json === undefined) {
		return '?';
	}

	let title = json.playing === true ? (typeof json.section === 'string' && json.section.trim() !== '' ? json.section.trim() : 'PLAY') : 'STOP';

	if (typeof json.queued === 'string' && json.queued.trim() !== '') {
		title += '\n> ' + json.queued.trim();
	}

	return title;
}
module.exports = { transportTitle }
