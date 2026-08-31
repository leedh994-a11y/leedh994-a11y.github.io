/**
 * Bridge Express req/res to Web Fetch API for mcp-handler.
 */
import express from "express";

export function expressToWebRequest(req) {
  const host = req.get("host") || "localhost";
  const proto = req.headers["x-forwarded-proto"] || req.protocol || "https";
  const url = `${proto}://${host}${req.originalUrl}`;

  const headers = new Headers();
  for (const [key, value] of Object.entries(req.headers)) {
    if (value == null) continue;
    if (Array.isArray(value)) {
      for (const v of value) headers.append(key, v);
    } else {
      headers.set(key, value);
    }
  }

  const hasBody = !["GET", "HEAD"].includes(req.method);
  const body = hasBody && req.body?.length ? req.body : undefined;

  return new Request(url, {
    method: req.method,
    headers,
    body,
    duplex: body ? "half" : undefined,
  });
}

export async function sendWebResponse(webResponse, res) {
  res.status(webResponse.status);
  webResponse.headers.forEach((value, key) => {
    if (key.toLowerCase() === "transfer-encoding") return;
    res.setHeader(key, value);
  });
  const buf = Buffer.from(await webResponse.arrayBuffer());
  res.send(buf);
}

export function mountMcpOnExpress(app, path, handler) {
  app.use(path, express.raw({ type: () => true, limit: "4mb" }));
  app.use(path, (req, res, next) => {
    if (!["GET", "POST", "DELETE", "OPTIONS"].includes(req.method)) return next();
    Promise.resolve()
      .then(async () => {
        const webReq = expressToWebRequest(req);
        const webRes = await handler(webReq);
        await sendWebResponse(webRes, res);
      })
      .catch((err) => {
        console.error("[mcp]", err);
        if (!res.headersSent) res.status(500).json({ error: err.message || "MCP handler error" });
      });
  });
}
