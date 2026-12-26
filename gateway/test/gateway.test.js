import assert from "node:assert/strict";
import { createServer } from "node:http";
import { mkdtemp, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { afterEach, beforeEach, test } from "node:test";
import { sign, toReading } from "../src/message.js";
import { Queue } from "../src/queue.js";
import { sendWaiting } from "../src/sender.js";
import { createGateway } from "../src/server.js";

const secret = "test-secret";
const quiet = { error() {} };
const message = (changes) => ({ message_id: "m-1", device: "SENSOR-1", temp_tenths: 435, measured_at: 1_798_286_400, ...changes });

let folder, queue, servers;
beforeEach(async () => {
  folder = await mkdtemp(join(tmpdir(), "gateway-"));
  queue = new Queue(folder);
  await queue.open();
  servers = [];
});
afterEach(async () => {
  servers.forEach((server) => (server.closeAllConnections(), server.close()));
  await rm(folder, { recursive: true });
});

async function start(server) {
  servers.push(server);
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  return `http://127.0.0.1:${server.address().port}`;
}

async function post(url, body, signature = sign(body, secret)) {
  const response = await fetch(`${url}/messages`, { method: "POST", body, headers: { "X-Signature": signature } });
  await response.text();
  return response.status;
}

/** Stands in for the Rails app. */
async function startApp(answer) {
  const received = [];
  const url = await start(
    createServer(async (request, response) => {
      let body = "";
      for await (const chunk of request) body += chunk;
      const { readings } = JSON.parse(body);
      received.push({ readings, authorization: request.headers.authorization });
      const { status = 200, results } = answer(readings);
      response.writeHead(status).end(JSON.stringify({ results }));
    }),
  );
  return { url, received };
}

test("a message is changed into our format", () => {
  assert.deepEqual(toReading(message()), { id: "m-1", sensor: "SENSOR-1", celsius: 43.5, taken_at: "2026-12-26T12:00:00.000Z" });
});

test("messages in the wrong format are refused", () => {
  const bad = [null, 5, {}, message({ message_id: "../../secret" }), message({ temp_tenths: "435" }), message({ measured_at: null }), message({ device: "" })];
  for (const item of bad) assert.equal(toReading(item), null);
});

test("a signed message is queued", async () => {
  const url = await start(createGateway(queue, { secret, log: quiet }));
  assert.equal(await post(url, JSON.stringify(message())), 202);
  assert.equal((await queue.oldest(10))[0].reading.id, "m-1");
});

test("forged, broken and huge messages are not queued", async () => {
  const url = await start(createGateway(queue, { secret, log: quiet }));
  const body = JSON.stringify(message());
  assert.equal(await post(url, body, sign(body, "another-secret")), 401);
  assert.equal(await post(url, body.replace("435", "600"), sign(body, secret)), 401);
  assert.equal(await post(url, body, ""), 401);
  assert.equal(await post(url, "{broken"), 400);
  assert.equal(await post(url, "x".repeat(20_000)), 413);
  assert.deepEqual(await queue.oldest(10), []);
});

test("saved and duplicate readings leave the queue, and rejected ones are set aside", async () => {
  for (const id of ["a", "b", "c"]) await queue.add(toReading(message({ message_id: id })));
  const app = await startApp(() => ({ results: [{ id: "a", status: "saved" }, { id: "b", status: "duplicate" }, { id: "c", status: "rejected" }] }));

  assert.equal(await sendWaiting(queue, { url: app.url, token: "t", log: quiet }), 3);
  assert.equal(app.received[0].authorization, "Bearer t");
  assert.deepEqual(await queue.oldest(10), []);
  assert.equal((await readdir(queue.rejected)).length, 1);
});

test("nothing is lost while the app is down, and the oldest go first afterwards", async () => {
  await queue.add(toReading(message({ message_id: "newer", measured_at: 1_798_286_500 })));
  await queue.add(toReading(message({ message_id: "older" })));

  assert.equal(await sendWaiting(queue, { url: "http://127.0.0.1:1", token: "t", log: quiet }), 0);
  const broken = await startApp(() => ({ status: 500 }));
  assert.equal(await sendWaiting(queue, { url: broken.url, token: "t", log: quiet }), 0);

  const app = await startApp((readings) => ({ results: readings.map(({ id }) => ({ id, status: "saved" })) }));
  assert.equal(await sendWaiting(new Queue(folder), { url: app.url, token: "t", log: quiet }), 2);
  assert.deepEqual(app.received[0].readings.map(({ id }) => id), ["older", "newer"]);
});
