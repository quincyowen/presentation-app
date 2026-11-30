function timerTitle(json, name) {
	if (!json || !Array.isArray(json.timers)) {
		return '--:--';
	}

	const wanted = String(name ?? '').trim().toLowerCase();
	for (const timer of json.timers) {
		if (timer && String(timer.name ?? '').trim().toLowerCase() === wanted) {
			let text = String(timer.text ?? '');
			if (timer.overrun === true) {
				text = '+' + text.replace(/^-/, '');
			}
			return text;
		}
	}

	return '--:--';
}
module.exports = { timerTitle }
