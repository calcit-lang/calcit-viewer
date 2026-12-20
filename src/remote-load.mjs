// Fetches a Calcit Snapshot or IR file from candidate raw URLs (with 404 fallback)
// and reads startup query parameters (?repo=... or ?url=...).
// Export names use snake_case so Calcit `:refer` names resolve to them.

/**
 * Fetch candidate URLs (newline-separated) in order, falling back on HTTP 404.
 * Calls `onOk(text, url)` on the first 2xx response, or `onErr(message)` on failure.
 */
export function fetch_candidates(urlsText, onOk, onErr) {
  const urls = String(urlsText || "")
    .split("\n")
    .map((u) => u.trim())
    .filter(Boolean);
  if (urls.length === 0) {
    onErr("No URL to fetch.");
    return;
  }
  (async () => {
    let lastError = "Failed to fetch remote file.";
    for (let i = 0; i < urls.length; i += 1) {
      const url = urls[i];
      const res = await fetch(url);
      if (res.ok) {
        const text = await res.text();
        onOk(text, url);
        return;
      }
      lastError = `Failed to fetch ${url} (HTTP ${res.status})`;
      if (res.status !== 404 || i === urls.length - 1) {
        onErr(lastError);
        return;
      }
    }
    onErr(lastError);
  })().catch((error) => {
    onErr(String(error?.message ?? error));
  });
}

/**
 * Read `?repo=` or `?url=` from the current page query string.
 * Returns an empty string when neither parameter is present or outside a browser.
 */
export function read_url_query() {
  if (typeof window === "undefined" || !window.location?.search) return "";
  const params = new URLSearchParams(window.location.search);
  const repo = params.get("repo");
  if (repo && repo.trim()) return repo.trim();
  const url = params.get("url");
  if (url && url.trim()) return url.trim();
  return "";
}
