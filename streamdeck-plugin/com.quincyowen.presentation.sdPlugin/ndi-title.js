function ndiTitle(json) {
	if (json === null || json === undefined) {
		return '?';
	}

	if (!Array.isArray(json.outputs)) {
		return 'NDI\n0';
	}

	let sum = 0;
	for (let entry of json.outputs) {
		if (entry !== null && typeof entry === 'object' && Number.isInteger(entry.connections) && entry.connections >= 0) {
			sum += entry.connections;
		}
	}

	return 'NDI\n' + sum;
}
module.exports = { ndiTitle }
