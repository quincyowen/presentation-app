export function addItemRequest(title, type) {
	title = title == null ? '' : String(title).trim();
	if (title === '') {
		title = 'Item';
	} else if (title.length > 60) {
		title = title.substring(0, 60);
	}

	const validTypes = ['song', 'scripture', 'sermon', 'announcement', 'header', 'media', 'other'];
	type = validTypes.includes(type) ? type : 'announcement';

	return {
		method: 'POST',
		path: '/v1/build/items',
		body: { title, type }
	};
}
