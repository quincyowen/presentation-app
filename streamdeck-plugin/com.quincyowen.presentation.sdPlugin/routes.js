const routes = {
	'com.quincyowen.presentation.next': '/v1/next',
	'com.quincyowen.presentation.previous': '/v1/previous',
	'com.quincyowen.presentation.clear': '/v1/clear',
	'com.quincyowen.presentation.logo': '/v1/clear-to-logo',
	'com.quincyowen.presentation.play': '/v1/transport/play',
	'com.quincyowen.presentation.stop': '/v1/transport/stop',
	'com.quincyowen.presentation.loop': '/v1/transport/loop',
	'com.quincyowen.presentation.vamp': '/v1/transport/vamp',
	'com.quincyowen.presentation.fade': '/v1/transport/fade',
}

function pathFor(action) {
	if (typeof action === 'string' && Object.hasOwn(routes, action)) {
		return routes[action]
	}
	return null
}

module.exports = { routes, pathFor }
