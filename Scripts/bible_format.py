def bible_format(root_tag, first_child_tag):
    """Identify a Bible XML file from its root tag and its root's first child tag (compare case-insensitively). Rules: root "xmlbible" -> "zefania"; root "osis" -> "osis"; root "bible" with child "testament" -> "beblia"; root "bible" with child "b" -> "opensong". Anything else -> None."""
    root_tag = root_tag.lower()
    first_child_tag = first_child_tag.lower()

    if root_tag == "xmlbible":
        return "zefania"
    elif root_tag == "osis":
        return "osis"
    elif root_tag == "bible":
        if first_child_tag == "testament":
            return "beblia"
        elif first_child_tag == "b":
            return "opensong"
    return None
