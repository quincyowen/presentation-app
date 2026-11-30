export function previewVariables(json) {
    json = json || {};
    const preview = json.preview || {};
    
    const preview_title = typeof preview.title === 'string' ? preview.title : '';
    const preview_section = typeof preview.section === 'string' ? preview.section : '';
    
    const liveIndex = Number(json.liveIndex);
    const slideCount = Number(json.slideCount);
    const slides_left = (Number.isFinite(liveIndex) && Number.isFinite(slideCount) && (slideCount - liveIndex - 1) >= 0) ? (slideCount - liveIndex - 1) : 0;
    
    return { preview_title, preview_section, slides_left };
}
