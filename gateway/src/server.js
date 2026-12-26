import { createServer } from "node:http";
import { isSignedBy, toReading } from "./message.js";

const MAX_BYTES = 10_000;

/** Receives messages from the sensor company. It only answers 202 once the reading is safely in the queue. */
export function createGateway(queue, { secret, log = console }) {
  return createServer(async (request, response) => {
    const answer = (status, text) => response.writeHead(status, { "Content-Type": "text/plain" }).end(text);
    try {
      if (request.method === "GET" && request.url === "/health") return answer(200, "ok");
      if (request.method !== "POST" || request.url !== "/messages") return answer(404, "Not found");

      const body = await readBody(request);
      if (body === null) return answer(413, "Too big");
      if (!isSignedBy(body, request.headers["x-signature"], secret)) return answer(401, "Wrong signature");

      const reading = toReading(parse(body));
      if (!reading) return answer(400, "Not a valid message");

      await queue.add(reading);
      answer(202, "Accepted");
    } catch (error) {
      log.error(error);
      if (!response.headersSent) answer(500, "Error");
    }
  });
}

async function readBody(request) {
  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size <= MAX_BYTES) chunks.push(chunk);
  }
  return size > MAX_BYTES ? null : Buffer.concat(chunks);
}

function parse(body) {
  try {
    return JSON.parse(body);
  } catch {
    return null;
  }
}
