function audioTitle(json) {
	if (json === null || json === undefined) {
		return '?';
	}
	if (json.audioPlaying === true) {
		return 'Audio\nON';
	}
	return 'Audio\nOFF';
}
module.exports = { audioTitle }
