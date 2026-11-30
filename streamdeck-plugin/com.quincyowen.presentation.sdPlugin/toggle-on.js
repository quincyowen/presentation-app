function toggleOn(json, action) {
    if (!json) {
        return false;
    }

    switch (action) {
        case 'com.quincyowen.presentation.loop':
            return json.loop === true;
        case 'com.quincyowen.presentation.vamp':
            return json.vamp === true;
        case 'com.quincyowen.presentation.immediate':
            return json.immediate === true;
        default:
            return false;
    }
}
module.exports = { toggleOn }
