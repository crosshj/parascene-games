// Local dev server routes for the map editor. Python runs the game's packers on save.
const { execFile } = require("node:child_process");
const { createHash } = require("node:crypto");
const fs = require("node:fs/promises");
const path = require("node:path");

const root = path.resolve(__dirname, "../..");
const helper = path.resolve(__dirname, "../map_editor.py");
const python = process.env.PYTHON || (process.platform === "win32" ? "python" : "python3");
const files = new Set(["index.html", "style.css", "editor.js", "formations.html", "formations.js"]);
let catalog;
let saving = false;

function run(args, input) {
  return new Promise((resolve, reject) => {
    const child = execFile(python, [helper, ...args], (err, stdout, stderr) => {
      if (!err) return resolve(stdout.trim());
      const failure = new Error(stderr.trim() || err.message);
      failure.status = err.code === 3 ? 409 : err.code === 2 ? 400 : 500;
      reject(failure);
    });
    child.stdin.on("error", reject);
    child.stdin.end(input);
  });
}

module.exports = async function editor(req, res, route, send, stream) {
  try {
    const read = req.method === "GET" || req.method === "HEAD";
    if (!read && req.method !== "POST") return send(res, 405, "Method not allowed");
    if (read && files.has(route || "index.html"))
      return stream(req, res, path.join(__dirname, route || "index.html"));
    catalog ??= run(["catalog"]).then(JSON.parse).catch(error => {
      catalog = undefined;
      throw error;
    });
    const { sheets, images, maps, scenes, festival, enemies } = await catalog;
    if (read && route === "festival") return send(res, 200, JSON.stringify(festival), "application/json");
    if (read && route === "catalog") return send(res, 200, JSON.stringify(sheets), "application/json");
    if (read && route === "scenes") return send(res, 200, JSON.stringify(scenes), "application/json");
    if (read && route === "enemies") return send(res, 200, JSON.stringify(enemies), "application/json");
    const i = route.indexOf("/");
    const kind = route.slice(0, i), key = route.slice(i + 1);
    const story = kind === "map" && Object.hasOwn(scenes, key);
    if (read && story) return send(res, 200, await run(["read-story",key]), "application/json");
    const isMap = kind === "map" && (story || Object.hasOwn(maps, key));
    const isSheet = kind === "sheet" && Object.hasOwn(sheets, key);
    if (read && (isMap || (kind === "image" && images.includes(key)))) {
      const data = await fs.readFile(path.join(root, isMap ? maps[key] : key));
      const revision = createHash("sha256").update(data).digest("hex");
      if (isMap) return send(res, 200, JSON.stringify({ map: JSON.parse(data), revision }), "application/json");
      res.setHeader("ETag", revision);
      return send(res, 200, data, "image/png");
    }
    if (read || !(isMap || isSheet)) return send(res, 404, "Not found");
    const port = req.socket.localPort;
    const host = req.headers.host;
    if (![ `localhost:${port}`, `127.0.0.1:${port}` ].includes(host) || req.headers.origin !== `http://${host}`)
      return send(res, 403, "Local editor origin required");
    if (saving) return send(res, 409, "Another save is in progress. Try again.");
    saving = true;
    try {
      const chunks = [];
      let size = 0;
      for await (const chunk of req) {
        size += chunk.length;
        if (size > 2_000_000) return send(res, 413, "Save exceeds size limit");
        chunks.push(chunk);
      }
      return send(res, 200, await run([kind, key], Buffer.concat(chunks)));
    } finally {
      saving = false;
    }
  } catch (error) {
    send(res, error.status || 500, error.message);
  }
};
