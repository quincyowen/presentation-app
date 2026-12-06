from datetime import date

def pretty_date(iso):
    """Turn a Planning Center ISO time like "2026-12-06T09:00:00Z" (or just "2026-12-06") into "Sun, Dec 6, 2026". Use only the date part (first 10 characters) with datetime.date.fromisoformat; weekday and month as 3-letter English names; day without a leading zero. Return None for an invalid date."""
    try:
        date_obj = date.fromisoformat(iso[:10])
        return date_obj.strftime("%a, %b %d, %Y").replace(" 0", " ")
    except ValueError:
        return None
