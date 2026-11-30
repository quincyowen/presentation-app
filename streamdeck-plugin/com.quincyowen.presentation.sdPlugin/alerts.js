function showAlertMessage(context) {
	context = String(context ?? '');
	return JSON.stringify({ event: 'showAlert', context });
}
function showOkMessage(context) {
	context = String(context ?? '');
	return JSON.stringify({ event: 'showOk', context });
}
module.exports = { showAlertMessage, showOkMessage }
