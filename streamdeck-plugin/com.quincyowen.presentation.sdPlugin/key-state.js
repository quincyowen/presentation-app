function stateMessage(context, on) {
	if (typeof context !== 'string' || context === '') {
		return null;
	}
	const state = on === true ? 1 : 0;
	return JSON.stringify({ event: 'setState', context, payload: { state } });
}
module.exports = { stateMessage }
