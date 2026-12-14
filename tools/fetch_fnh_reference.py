"""Download the Fear & Hunger reference copy for CONSULTATION ONLY.

Usage: python3 tools/fetch_fnh_reference.py [output_dir]   (default: ~/fnh-ref, outside the repo)
Never copy any of these files into this repository.
"""
import concurrent.futures as cf
import html, json, os, sys, urllib.request

LINK = "01a27589-faf0-7ac4-910c-0f41f1cd0ea8"
UA = {"User-Agent": "Mozilla/5.0", "Accept": "application/json"}
out = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/fnh-ref")


def fetch(url, headers=UA):
    return urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=60).read()


page = fetch(f"https://www.swisstransfer.com/dl/{LINK}", {"User-Agent": "Mozilla/5.0"}).decode()
i = page.find("data-page"); j = page.find(">", i) + 1; k = page.find("</script>", j)
files = json.loads(html.unescape(page[j:k]))["props"]["transfer"]["files"]


def get(f):
    path = os.path.join(out, f["path"])
    if os.path.exists(path) and os.path.getsize(path) == f["size"]:
        return 0
    os.makedirs(os.path.dirname(path), exist_ok=True)
    err = None
    for _ in range(4):
        try:
            u = json.loads(fetch(f"https://www.swisstransfer.com/api/1/links/{LINK}/files/{f['id']}"))["data"]
            urllib.request.urlretrieve(u["url"] if isinstance(u, dict) else u, path)
            return 0
        except Exception as e:
            err = e
    print("FAIL", path, err)
    return 1


with cf.ThreadPoolExecutor(16) as ex:
    fails = sum(ex.map(get, files))
print(len(files), "files ->", out, "| failures:", fails)
