function checklistTitle(json) {
	if (json === null || json === undefined) {
		return '?';
	}

	if (!Array.isArray(json.checks) || json.checks.filter(check => check !== null && typeof check === 'object').length === 0) {
		return 'No\nchecks';
	}

	const failing = json.checks.filter(check => check !== null && typeof check === 'object' && check.ok !== true).length;

	return failing === 0 ? 'Ready' : 'Check\n' + failing;
}
module.exports = { checklistTitle }
