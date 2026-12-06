def contrast_ratio(rgb1, rgb2):
    """WCAG contrast ratio of two (r, g, b) tuples (0-255). For each colour: c = v/255; lin = c/12.92 if c <= 0.03928 else ((c+0.055)/1.055)**2.4; L = 0.2126*R + 0.7152*G + 0.0722*B. Ratio = (Lmax + 0.05) / (Lmin + 0.05), rounded to 2 decimals."""
    def relative_luminance(rgb):
        r, g, b = rgb
        r /= 255
        g /= 255
        b /= 255
        r = r / 12.92 if r <= 0.03928 else ((r + 0.055) / 1.055) ** 2.4
        g = g / 12.92 if g <= 0.03928 else ((g + 0.055) / 1.055) ** 2.4
        b = b / 12.92 if b <= 0.03928 else ((b + 0.055) / 1.055) ** 2.4
        return 0.2126 * r + 0.7152 * g + 0.0722 * b

    l1 = relative_luminance(rgb1)
    l2 = relative_luminance(rgb2)
    lmax = max(l1, l2)
    lmin = min(l1, l2)
    ratio = (lmax + 0.05) / (lmin + 0.05)
    return round(ratio, 2)
