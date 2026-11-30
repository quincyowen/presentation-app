function liveTitle(json) {
    if (json == null) {
        return '?';
    }

    const live = json.live;
    if (live == null || typeof live !== 'object') {
        return 'Clear';
    }

    let title = live.title;
    if (typeof title !== 'string' || title.trim() === '') {
        return 'Clear';
    }

    title = title.trim();
    if (title.length > 10) {
        title = title.substring(0, 9) + '…';
    }

    let section = live.section;
    if (typeof section === 'string' && section.trim() !== '') {
        section = '\n' + section.trim();
    } else {
        section = '';
    }

    return title + section;
}
module.exports = { liveTitle }
