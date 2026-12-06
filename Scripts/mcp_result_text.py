def result_text(result):
    """Extract readable text from an MCP tool result dict. Take result["content"] (a list, missing -> []); keep items whose "type" is "text" and join their "text" values with "\n". If result.get("isError") is true, prefix "Error: ". Return "" when there is no text (and no prefix in that case)."""
    content = result.get("content", [])
    text_items = [item["text"] for item in content if item.get("type") == "text"]
    text = "\n".join(text_items)
    if result.get("isError") and text:
        text = f"Error: {text}"
    return text
