/* Local stand-in for the GitHub Pages site in this folder.
 * The published site is this folder plus the web disc and the mp3s.
 *
 *   npm start
 */
const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const os = require("node:os");
const { execFileSync } = require("node:child_process");
const { gamePage, games } = require("./game-pages.js");

const mapEditor = require("../dragonkin/tools/map_editor/server.js");
const editorPath = "/dragonkin/map-editor/";
const soundTest = require("../dragonkin/tools/sound-test/server.js");
const port = Number(process.argv[2] || process.env.PORT || 8643);
const site = __dirname;
const repo = path.resolve(site, "..");

const types = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".mp3": "audio/mpeg",
  ".bin": "application/octet-stream",
  ".zip": "application/zip",
  ".png": "image/png",
  ".svg": "image/svg+xml",
  ".woff2": "font/woff2",
  ".ttf": "font/ttf",
  ".css": "text/css; charset=utf-8"
};

function headers(extra) {
  return Object.assign({
    "Cross-Origin-Opener-Policy": "same-origin",
    "Cross-Origin-Embedder-Policy": "require-corp",
    "Cache-Control": "no-cache"
  }, extra);
}

function send(res, status, body, type) {
  const data = Buffer.from(body);
  res.writeHead(status, headers({
    "Content-Type": type || "text/plain; charset=utf-8",
    "Content-Length": data.length
  }));
  res.end(data);
}

function inside(root, file) {
  return file === root || file.startsWith(root + path.sep);
}

function cachedZip(zipName, dir, names) {
  const zip = path.join(os.tmpdir(), zipName);
  const newest = Math.max(...names.map((f) => fs.statSync(path.join(dir, f)).mtimeMs));
  if (!fs.existsSync(zip) || fs.statSync(zip).mtimeMs < newest) {
    fs.rmSync(zip, { force: true });
    execFileSync("zip", ["-q", "-9", zip, ...names], { cwd: dir });
  }
  return zip;
}

/* Local builds remain downloadable here; the published player uses Releases. */
function discZip() {
  return cachedZip("parascene-runner.zip", path.join(repo, "build"), ["runner.cue", "runner.bin"]);
}

function resolve(urlPath) {
  if (urlPath === "/build/runner-web.bin")
    return path.join(repo, "build", "runner-web.bin");
  if (urlPath === "/build/runner.zip") {
    try { return discZip(); } catch { return null; }
  }
  if (urlPath === "/build/dragonkin.sfc")
    return path.join(repo, "build", "dragonkin.sfc");
  if (urlPath === "/build/dragonkin-dev.sfc")
    return path.join(repo, "build", "dragonkin-dev.sfc");
  if (urlPath === "/build/dragonkin.zip") {
    try {
      return cachedZip("parascene-dragonkin.zip", path.join(repo, "build"), ["dragonkin.sfc"]);
    } catch { return null; }
  }
  if (urlPath === "/dragonkin/cover.png")
    return path.join(repo, "dragonkin", "build", "cover.png");
  if (urlPath === "/runner/cover.png" || urlPath === "/runner/share.png")
    return path.join(repo, urlPath);
  if (urlPath.startsWith("/runner/audio/")) {
    const name = urlPath.slice("/runner/audio/".length);
    if (!name || (name.includes("/") && !name.startsWith("menu/")) || name.includes("\\") || name.includes(".."))
      return null;
    const file = path.resolve(repo, "runner", "audio", name);
    return inside(path.resolve(repo, "runner", "audio"), file) ? file : null;
  }
  const rel = urlPath.replace(/^\/+/, "");
  const file = path.resolve(site, rel);
  return inside(site, file) ? file : null;
}

function stream(req, res, file) {
  fs.stat(file, (err, st) => {
    if (err || !st.isFile())
      return send(res, 404, "Not found");
    const type = types[path.extname(file).toLowerCase()] || "application/octet-stream";
    const base = headers({
      "Content-Type": type,
      "Accept-Ranges": "bytes"
    });
    let start = 0;
    let end = st.size - 1;
    let status = 200;
    const range = req.headers.range;
    if (range) {
      const match = /^bytes=(\d*)-(\d*)$/.exec(range);
      if (!match) {
        res.writeHead(416, headers({ "Content-Range": `bytes */${st.size}` }));
        return res.end();
      }
      if (match[1] === "") {
        const n = Number(match[2]);
        start = Math.max(0, st.size - n);
      } else {
        start = Number(match[1]);
        if (match[2] !== "")
          end = Number(match[2]);
      }
      if (!Number.isFinite(start) || !Number.isFinite(end) || start > end || start >= st.size) {
        res.writeHead(416, headers({ "Content-Range": `bytes */${st.size}` }));
        return res.end();
      }
      end = Math.min(end, st.size - 1);
      status = 206;
      base["Content-Range"] = `bytes ${start}-${end}/${st.size}`;
    }
    base["Content-Length"] = end - start + 1;
    res.writeHead(status, base);
    if (req.method === "HEAD")
      return res.end();
    fs.createReadStream(file, { start, end }).pipe(res);
  });
}

const server = http.createServer((req, res) => {
  let urlPath;
  try {
    urlPath = decodeURIComponent(new URL(req.url, "http://127.0.0.1").pathname);
  } catch {
    return send(res, 400, "Bad request");
  }
  if (urlPath.startsWith(editorPath))
    return mapEditor(req, res, urlPath.slice(editorPath.length), send, stream);
  if (req.method !== "GET" && req.method !== "HEAD")
    return send(res, 405, "Method not allowed");
  if (urlPath === editorPath.slice(0, -1)) {
    res.writeHead(302, headers({ Location: editorPath }));
    return res.end();
  }
  const soundPath = "/dragonkin/sound-test/";
  if (urlPath === soundPath.slice(0,-1)) {
    res.writeHead(302, headers({ Location: soundPath }));
    return res.end();
  }
  if (urlPath.startsWith(soundPath))
    return soundTest(req, res, urlPath.slice(soundPath.length), send, stream);
  const bare = /^\/([a-z0-9-]+)$/.exec(urlPath);
  try {
    if (bare && games(site).some((g) => g.id === bare[1])) {
      res.writeHead(301, headers({ Location: urlPath + "/" }));
      return res.end();
    }
  } catch { /* no manifest; fall through */ }
  if (urlPath.endsWith("/"))
    urlPath += "index.html";
  const page = /^\/([a-z0-9-]+)\/index\.html$/.exec(urlPath);
  if (page) {
    try {
      const game = games(site).find((g) => g.id === page[1]);
      if (game) {
        let html = fs.readFileSync(path.join(site, "index.html"), "utf8");
        if (game.id === "dragonkin")
          html = html.replace("</header>", `<a href="${editorPath}">Map editor</a></header>`);
        return send(res, 200, req.method === "HEAD" ? "" : gamePage(html, game), types[".html"]);
      }
    } catch {
      return send(res, 500, "No manifest");
    }
  }
  if (urlPath === "/manifest.json") {
    const manifest = fs.readFileSync(path.join(site, "manifest.json"));
    return send(res, 200, req.method === "HEAD" ? "" : manifest, types[".json"]);
  }
  const file = resolve(urlPath);
  if (!file)
    return send(res, 404, "Not found");
  stream(req, res, file);
});

server.listen(port, "127.0.0.1", () => {
  console.log(`Parascene on http://127.0.0.1:${port}/`);
  console.log(`Runner on http://127.0.0.1:${port}/runner/`);
  console.log(`Map editor on http://127.0.0.1:${port}${editorPath}`);
  console.log(`Sound test on http://127.0.0.1:${port}/dragonkin/sound-test/`);
  console.log(`Dragonkin on http://127.0.0.1:${port}/dragonkin/`);
});
