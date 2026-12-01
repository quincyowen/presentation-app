function previewTitle(json) {
	if (json === null || json === undefined) {
		return '?';
	}

	const preview = json.preview;
	if (typeof preview !== 'object' || preview === null || typeof preview.title !== 'string' || preview.title.trim() === '') {
		return 'End';
	}

	let title = preview.title.trim();
	if (title.length > 10) {
		title = title.substring(0, 9) + '…';
	}

	if (typeof preview.section === 'string' && preview.section.trim() !== '') {
		title += '\n' + preview.section.trim();
	}

	return title;
}
module.exports = { previewTitle }
