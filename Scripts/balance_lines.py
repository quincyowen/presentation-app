def balance_two_lines(lines):
    """Lyric slide balancing. lines is a list of strings (words separated by single spaces). If there are exactly 2 lines, the second has exactly one word and the first has 3 or more words, move the first line's last word to the start of the second line. Return a new list; otherwise return a copy unchanged."""
    if len(lines) == 2 and len(lines[1].split()) == 1 and len(lines[0].split()) >= 3:
        first_line_words = lines[0].split()
        last_word = first_line_words.pop()
        new_first_line = ' '.join(first_line_words)
        new_second_line = f"{last_word} {lines[1]}"
        return [new_first_line, new_second_line]
    else:
        return lines.copy()
