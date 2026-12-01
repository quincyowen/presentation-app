function cpuTitle(json) {
	if (json === null || json === undefined) {
		return '?';
	}

	const v = json.processCPU;
	if (typeof v === 'number' && Number.isFinite(v) && v >= 0) {
		return 'CPU\n' + Math.round(v) + '%';
	} else {
		return 'CPU\n--';
	}
}
module.exports = { cpuTitle }
