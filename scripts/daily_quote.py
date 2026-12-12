#!/usr/bin/env python3
"""Fetch a daily quote + author from Douban.

1. Douban club timeline (#果麦日签#) for quote text.
2. Douban book subject search for the quote, first result's abstract
   starts with the author line.
"""
import datetime
import html
import json
import re
import sys
import urllib.parse
import urllib.request

UA = ("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
      "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36")
TIMELINE = "https://www.douban.com/club/guomaimai/timeline"
SEARCH = "https://book.douban.com/subject_search?search_text={}&cat=1001"


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Referer": "https://www.douban.com/"})
    with urllib.request.urlopen(req, timeout=20) as resp:
        return resp.read().decode("utf-8", "ignore")


def quotes_from_timeline(page):
    out = []
    for m in re.finditer(r"果麦日签</a>#\s*(.*?)</p>", page, re.S):
        text = html.unescape(re.sub(r"<[^>]+>", "", m.group(1))).strip()
        if text:
            out.append(text)
    return out


def clean_author(text):
    text = re.sub(r"^\[[^\]]*\]\s*", "", text).strip()
    return text


def author_for(quote):
    page = None
    for length in (24, 18, 12):
        try:
            page = fetch(SEARCH.format(urllib.parse.quote(quote[:length])))
        except Exception:
            continue
        if "window.__DATA__" in page:
            break
    if page is None:
        return None
    m = re.search(r"window\.__DATA__\s*=\s*(\{.*?\});", page, re.S)
    if not m:
        return None
    try:
        data = json.loads(m.group(1))
    except Exception:
        return None
    items = data.get("items") or []
    if not items:
        return None
    abstract = items[0].get("abstract", "")
    first = re.split(r"\s*/\s*", abstract)[0].strip()
    return clean_author(first) or None


def pick(quotes, day):
    if not quotes:
        return None
    return quotes[day % len(quotes)]


def main():
    day = int(sys.argv[1]) if len(sys.argv) > 1 else datetime.date.today().strftime("%Y%m%d")
    try:
        quotes = quotes_from_timeline(fetch(TIMELINE))
    except Exception as exc:
        print(json.dumps({"error": str(exc)}, ensure_ascii=False))
        return 1
    quote = pick(quotes, int(day))
    author = author_for(quote) if quote else None
    print(json.dumps({"date": str(day), "quote": quote, "author": author}, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
